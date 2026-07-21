module EGrabberCUDAExt

using CUDA
import EGrabber

function EGrabber.NvidiaRdmaMemory(buffer::CUDA.CuArray{UInt8}; user_pointer::Ptr{Cvoid}=C_NULL)
    device_ptr = Ptr{Cvoid}(UInt(CUDA.pointer(buffer)))
    GC.@preserve buffer begin
        return EGrabber.NvidiaRdmaMemory(
            device_ptr,
            length(buffer);
            user_pointer=user_pointer,
            owner=buffer,
        )
    end
end

end
