using CUDA
using EGrabber
using Test

@testset "CUDA extension" begin
    @test CUDA.functional()
    buffer = CUDA.zeros(UInt8, 64)
    @test Base.get_extension(EGrabber, :EGrabberCUDAExt) !== nothing
    @test hasmethod(EGrabber.NvidiaRdmaMemory, Tuple{typeof(buffer)})
    @test Ptr{Cvoid}(UInt(CUDA.pointer(buffer))) != C_NULL
    memory = EGrabber.NvidiaRdmaMemory(buffer)
    @test memory.device_address == Ptr{Cvoid}(UInt(CUDA.pointer(buffer)))
    @test memory.size == sizeof(buffer)
    @test memory.owner === buffer
    finalize(memory)
    @test Array(buffer) == zeros(UInt8, 64)
end
