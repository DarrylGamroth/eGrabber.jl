# Spec: Julia GenICam Access via Euresys eGrabber

## Purpose
Evaluate whether a Julia library can use the Euresys eGrabber stack to read CoaXPress, Camera Link, and GigE Vision cameras via GenICam/GenTL, avoiding a direct C++ wrapper.

## Context
- Existing assets include GenTL producers (`coaxlink.cti`, `grablink.cti`, `gigelink.cti`) and the core shared libraries in eGrabber 26.06.1.23.
- Euresys ships a Python wrapper that uses `ctypes` rather than C++ bindings, suggesting a stable C ABI surface.

## Evidence From This Distribution
- C ABI library present under `/opt/euresys/egrabber/lib/x86_64/libegrabber.so` (exports `eu*` symbols visible via `nm -D`).
- C API header generated under `/opt/euresys/egrabber/include/internal/generated/cEGrabber.generated.h`.
- C types header generated under `/opt/euresys/egrabber/include/internal/generated/cEGrabberTypes.generated.h`.
- C helper APIs for `std::string` and `std::vector` are present in the C ABI (`eustd_string_create`, `eustd_string_destroy`, `eustd_vector_*`).
- Python wrapper uses `ctypes` with the C ABI (`/tmp/egrabber_py/egrabber/generated/cEGrabber.py`, `egrabber/utils.py`) and defines conversions for `std_string` and vectors, which can be mirrored in Julia.

## Feasibility Verdict
**Yes, it is feasible** to implement a Julia wrapper without C++ by binding to the exported C ABI in `libegrabber.so`.

Key reasons:
- The C ABI exists and is already consumed by a Python wrapper, indicating intended external use.
- The ABI includes opaque handle types and helper APIs to manage C++ STL-backed objects (`std_string`, `std_vector_*`), removing the need for direct C++ interop.
- GenTL producers for CoaXPress, Camera Link, and GigE Vision are present as `.cti` files in the distribution.

## Proposed Technical Approach
### 1) Load the Euresys C ABI in Julia
- Use `Libdl.dlopen` or `ccall` with an absolute path to `libegrabber.so`.
- Support environment overrides similar to the Python wrapper (e.g., `EURESYS_EGRABBER_LIB64`).

### 2) Bind to C ABI types and helpers
- Define Julia `struct` wrappers for opaque handles such as `Eur_EGenTL`, `Eur_EGrabberBase`, `Eur_EGrabberDiscovery`, etc. (all pointer-like types from `cEGrabberTypes.generated.h`).
- Wrap `std_string` and `std_vector_*` using the C helper functions (`eustd_string_create`, `eustd_string_c_str`, `eustd_vector_char_*`, `eustd_vector_std_string_*`).
- Mirror the Python conversion helpers in `egrabber/utils.py` to ensure correct ownership and cleanup.

### 3) Use EGenTL + EGrabber C API for enumeration and streaming
- Create `Eur_EGenTL` via `Eur_EGenTL_create__from__const_char_p` or use `Eur_getEuresysCtiPath` to get the default CTI.
- Enumerate interfaces, devices, and streams using the `Eur_EGrabberDiscovery_*` functions.
- Support both `CallbackOnDemand` and `CallbackSingleThread` through the same
  high-level grabber API. Select the callback model when constructing the
  grabber.
- Configure GenICam features through `get/set` functions on modules (System/Interface/Device/Stream/Remote).
- Start acquisition and retrieve buffers using the buffer APIs exposed in the C ABI.

### 4) Address callback and threading model
- Use `CallbackOnDemand` when the application owns event polling. Use
  `CallbackSingleThread` when the SDK should deliver all enabled events
  sequentially on one SDK-owned thread. Julia enters through a typed
  `@cfunction` trampoline, and callback exceptions are retained for the control
  thread rather than unwinding through C.
- If callbacks are needed, use `@cfunction` and ensure Julia GC safety when passing function pointers to C.

### 5) GenTL Producer selection
- The CTI producers are located in the eGrabber library directory:
  - CoaXPress: `coaxlink.cti`
  - Camera Link: `grablink.cti`
  - GigE Vision: `gigelink.cti`
- Use explicit CTI paths with `Eur_EGenTL_create__from__const_char_p` or rely on Euresys defaults (e.g., `EURESYS_DEFAULT_GENTL_PRODUCER`).

## Error Definitions
- `src/errors.jl` contains the base exception types, error formatting helpers, and runtime error translation (`_check`, GenTL/GenApi error decoding).
- `src/errors_generated.jl` is auto-generated and contains the catalog of specific `EGrabberError` subtypes; it is included from `errors.jl`.
- Both are required: the generated file provides the exhaustive list, while the hand-written file wires those types into the error-handling pipeline.

## Risks and Unknowns
- **Licensing**: The Euresys EULA may restrict redistribution or deployment patterns. This package does not redistribute the SDK binaries.
- **ABI stability**: The generated C API is versioned with eGrabber releases; bindings must be updated when upgrading.
- **Memory ownership**: All `std_*` wrappers must be created and destroyed via Euresys helper APIs to avoid leaks or crashes.
- **Callback safety**: Julia callbacks must remain rooted; background threads may interact with Julia runtime constraints.
- **Deployment**: The runtime needs the Euresys driver stack and compatible `libstdc++` to match the shipped binaries.

## Minimal Viable Wrapper (MVP) Scope
- Load `libegrabber.so` and `coaxlink.cti` / `grablink.cti` / `gigelink.cti`.
- Enumerate cameras via `Eur_EGrabberDiscovery`.
- Open a grabber, configure a few GenICam features, start acquisition, and pull frames to a Julia array.

## Recommendation
Proceed with a Julia wrapper around the C ABI. The Python wrapper is a direct precedent, and the C ABI exposes all required GenTL and GenICam controls without C++ interop. The primary work is in defining Julia FFI types and safe conversions for the STL-backed helper types.

## Idiomatic Julia API Notes
- Use multiple dispatch instead of module type branching. For example, module operations now call dispatch helpers like `_get_string_list(mod, ...)` and `_execute_feature(mod, ...)` rather than `if mod isa ...`.
- Memory types, including Linux `DmaBufMemory`, are unified under `AbstractEGrabberMemory`, with a lightweight trait `memory_kind(::AbstractEGrabberMemory)` that returns the memory type so downstream packages can extend memory handling without editing core code.
- `BufferIndexRange` is iterable, enabling `for index in range` loops instead of manual index math.

## CUDA / NVIDIA RDMA Sketch
The Julia bindings expose `NvidiaRdmaMemory` and `announce_and_queue`, which are the same eGrabber primitives used by the C++ CUDA samples. You can allocate a CUDA device buffer with CUDA.jl, hand its device pointer to `NvidiaRdmaMemory`, and then announce/queue that memory so the grabber DMA writes frames directly into GPU memory.

This sketch mirrors the intent of `500-grabn-cuda-process.cu` (device buffer, grab loop, GPU processing), but uses CUDA.jl kernels. It is illustrative and omits error handling and camera configuration details.

```julia
using EGrabber
using CUDA

gentl = EGenTL()
discovery = EGrabberDiscovery(gentl)
discover!(discovery)
info = discovery.egrabbers[1]
grabber = Grabber(info)

payload = get_payload_size(grabber) # bytes per frame
frames_per_batch = 1
device_bytes = payload * frames_per_batch

# Allocate a CUDA device buffer (raw bytes).
d_buf = CUDA.CuArray{UInt8}(undef, device_bytes)

rdma = NvidiaRdmaMemory(d_buf)
range = announce_and_queue(grabber, rdma)

start!(grabber)
nbd = pop(grabber) # obtain buffer event

# GPU processing example (replace with your kernel).
@cuda threads=256 blocks=cld(device_bytes, 256) function noop!(buf)
    i = (blockIdx().x - 1) * blockDim().x + threadIdx().x
    if i <= length(buf)
        buf[i] = buf[i]
    end
end
noop!(d_buf)

queue(grabber, range) # re-queue the RDMA buffer
stop!(grabber)
```

Notes:
- `payload` should match the camera stream payload size; for multi-buffer workflows, allocate and announce multiple `NvidiaRdmaMemory` buffers.
- Use `CUDA.@sync` if you need to synchronize GPU work before re-queueing or reading back results.
- This assumes the eGrabber driver stack is configured for NVIDIA RDMA and that the camera/producer supports it.
- The CUDA extension retains the `CuArray` while its `NvidiaRdmaMemory` is alive; the grabber in turn retains announced external memory until `revoke` is called.
