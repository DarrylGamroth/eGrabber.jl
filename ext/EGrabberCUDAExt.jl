module EGrabberCUDAExt

using CUDA
using EGrabber

function EGrabber.NvidiaRdmaMemory(buffer::CUDA.CuArray{UInt8}; user_pointer::Ptr{Cvoid}=C_NULL)
    device_ptr = unsafe_convert(Ptr{Cvoid}, buffer)
    return EGrabber.NvidiaRdmaMemory(device_ptr, length(buffer); user_pointer=user_pointer)
end

end
