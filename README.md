# EGrabber.jl

Julia bindings and a Julia-friendly API for Euresys eGrabber 26.06.1.23.

## Requirements

- Julia 1.12 or later
- eGrabber 26.06 installed locally

On Linux, the package auto-detects the standard installation under
`/opt/euresys/egrabber`. Set `EURESYS_EGRABBER_LIB64` to either the eGrabber
library directory or the full `libegrabber.so` path for a custom installation.

## Example

```julia
using EGrabber

counts = discover_counts()
@show counts

EGenTL() do gentl
    @show gc_get_info(gentl, TL_INFO_VERSION)
    @show image_get_pixel_format(gentl, UInt64(0x01080001))
end
```

See [`examples/`](examples/) for discovery, inventory, and acquisition examples.

## External memory

On Linux, announce an exported DMA-BUF file descriptor with:

```julia
memory = DmaBufMemory(fd, byte_count, offset; owner=exporting_object)
range = announce_and_queue(grabber, memory)
```

The package does not close `fd`; keep it open until `revoke(grabber, range)`
returns. The optional `owner` reference keeps the exporting object alive over
the same interval.

With CUDA.jl loaded, `NvidiaRdmaMemory(::CUDA.CuArray{UInt8})` obtains the CUDA
device address and retains the array while its buffers are announced.

## Allocation-free acquisition

After setup and warmup, the in-place path `grab!` → `buffer_info!` → `push!`
performs zero Julia heap allocations on the tested Julia 1.12 / eGrabber 26.06
configuration. Pixel-format strings must be cached outside the hot loop:

```julia
view = BufferInfoView()
grab!(buffer, grabber) # warm the exact path once
buffer_info!(view, buffer; copy_pixel_format=false)
push!(buffer)

# Repeated hot path
grab!(buffer, grabber)
buffer_info!(view, buffer; copy_pixel_format=false)
ptr = buffer_ptr(view)
nbytes = buffer_size(view)
push!(buffer)
```

The contract covers successful steady-state calls with reusable objects; setup,
first-call compilation, copied strings, logging, callbacks, and exception paths
are excluded. Zero allocation prevents this path from initiating Julia GC, but
other allocating Julia tasks can still initiate a process-wide collection.

## SDK-owned callback thread

Select eGrabber's single-thread callback model when the SDK should deliver
enabled events sequentially from its own thread:

```julia
grabber = Grabber(camera; callback_model=CallbackSingleThread)
register_callback(grabber, NewBufferData, on_buffer; context=state)
enable_event(grabber, NewBufferData)
start!(grabber)
```

The callback enters Julia through a concrete `@cfunction` trampoline. The
registration roots the callable and its concrete context until it is removed.
Exceptions never unwind through C; call `check_callback_error(grabber)` from a
control thread to rethrow a captured exception. Stop acquisition, disable the
event, and remove the callback before releasing announced buffers.

The connected-camera suite verifies callback delivery from the SDK-owned
thread and zero Julia heap allocation in the warmed buffer bind, inspect, and
return body.

## Application-owned on-demand loop

Use `CallbackOnDemand` when a caller such as `PipeWireAO.RTCDataLoop` owns the
polling duty cycle:

```julia
grabber = Grabber(camera; callback_model=CallbackOnDemand)
register_callback(grabber, NewBufferData, on_buffer; context=state)
enable_event(grabber, NewBufferData)

worked = try_process_event(grabber)
```

`try_process_event` checks and processes at most one pending event without
waiting. Its warmed successful path, including a reusable NewBuffer callback,
is allocation-free. `DataStreamData` callbacks receive a
`BorrowedDataStreamData` value so transport events such as
`StartOfCameraReadout` do not create owning wrappers or finalizers in that
duty cycle.

## Testing

The default suite contains deterministic unit tests and package-quality checks.
It does not load eGrabber or require an installed SDK or camera:

```bash
julia --project=. -e 'using Pkg; Pkg.test()'
```

To validate the locally installed SDK and run discovery without requiring a
camera:

```bash
EGRABBER_INTEGRATION_TESTS=true julia --project=. -e 'using Pkg; Pkg.test()'
```

The camera-connected suite runs all of the default and SDK integration tests,
then acquires real frames from the first discovered data stream:

```bash
EGRABBER_ACQUISITION_TESTS=true julia --project=. -e 'using Pkg; Pkg.test()'
```

This suite fails if no data stream is available. It also enforces the
steady-state zero-allocation acquisition contract.

The CUDA extension has a separate GPU test. Add CUDA to the active environment,
then run:

```bash
julia --project=. test/cuda.jl
```

The package does not download or redistribute eGrabber. All SDK-backed tests
and runtime calls use the locally installed Euresys libraries.

## Regenerating bindings

The low-level C bindings and Python-generated constants are checked into the
repository. Regenerate them against the installed SDK with:

```bash
julia --project=gen gen/gen-bindings.jl
```

See [`gen/README.md`](gen/README.md) for wheel selection and other details.
