# Spec: Julia GenICam Access via Euresys eGrabber

## Purpose
Evaluate whether a Julia library can use the Euresys eGrabber stack to read CoaXPress, Camera Link, and GigE Vision cameras via GenICam/GenTL, avoiding a direct C++ wrapper.

## Context
- Existing assets include GenTL producers (`coaxlink.cti`, `grablink.cti`, `gigelink.cti`) and the core shared libraries in `egrabber-linux-x86_64-25.10.0.53/lib/x86_64`.
- Euresys ships a Python wrapper that uses `ctypes` rather than C++ bindings, suggesting a stable C ABI surface.

## Evidence From This Distribution
- C ABI library present: `egrabber-linux-x86_64-25.10.0.53/lib/x86_64/libegrabber.so` (exports `eu*` symbols visible via `nm -D`).
- C API header generated: `egrabber-linux-x86_64-25.10.0.53/include/internal/generated/cEGrabber.generated.h`.
- C types header generated: `egrabber-linux-x86_64-25.10.0.53/include/internal/generated/cEGrabberTypes.generated.h`.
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
- Instantiate a grabber via `Eur_EGrabber_CallbackOnDemand_*` APIs for a simpler callback model initially.
- Configure GenICam features through `get/set` functions on modules (System/Interface/Device/Stream/Remote).
- Start acquisition and retrieve buffers using the buffer APIs exposed in the C ABI.

### 4) Address callback and threading model
- Use `CallbackOnDemand` to avoid multi-threaded callbacks early.
- If callbacks are needed, use `@cfunction` and ensure Julia GC safety when passing function pointers to C.

### 5) GenTL Producer selection
- The CTI producers are located in `egrabber-linux-x86_64-25.10.0.53/lib/x86_64`:
  - CoaXPress: `coaxlink.cti`
  - Camera Link: `grablink.cti`
  - GigE Vision: `gigelink.cti`
- Use explicit CTI paths with `Eur_EGenTL_create__from__const_char_p` or rely on Euresys defaults (e.g., `EURESYS_DEFAULT_GENTL_PRODUCER`).

## Risks and Unknowns
- **Licensing**: The Euresys EULA in `egrabber-linux-x86_64-25.10.0.53/doc/EULA` may restrict redistribution or deployment patterns.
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
