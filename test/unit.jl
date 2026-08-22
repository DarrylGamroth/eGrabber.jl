@testset "Package metadata and generated API" begin
    @test EGrabber.EGRABBER_VERSION == "26.06.1.23"
    @test EGrabber.GC_ERR_CUSTOM_IMAGE_SAVE_ERROR == -10201
    @test EGrabber.GC_ERR_CUSTOM_IMAGE_SAVE_TOO_LARGE_ERROR == -10202
    @test EGrabber.DEVICE_INFO_CUSTOM_IS_REMOTE_READY == 1149
    @test EGrabber.PFNC_Mono8 == 0x01080001
    @test EGrabber.PFNC_BayerRG8 == 0x01080009
    @test !isdefined(EGrabber.LibEGrabber, :GCInitLib)
    @test !isdefined(EGrabber.LibEGrabber, :ImageGet)
end

@testset "Idiomatic API bindings" begin
    @test EGrabber.Grabber === EGrabber.EGrabber
    @test EGrabber.push! === Base.push!
    @test EGrabber.pop! === Base.pop!
    @test :buffer_index_at in names(EGrabber)
    @test :get_buffer_info in names(EGrabber)
    @test hasmethod(EGrabber.Buffer, Tuple{Function,EGrabber.EGrabber})
    @test hasmethod(EGrabber.set!, Tuple{EGrabber.AbstractModule,String,Int})
    @test hasmethod(EGrabber.execute!, Tuple{EGrabber.AbstractModule,String})
    @test EGrabber._acquisition_queue_type(EGrabber.ACQ_QUEUE_ALL_DISCARD) ==
          EGrabber.LibEGrabber.ACQ_QUEUE_ALL_DISCARD
    @test hasmethod(close, Tuple{EGrabber.IoToolboxData})
    @test hasmethod(close, Tuple{EGrabber.RemoteDeviceData})
    @test isbitstype(EGrabber.BorrowedDataStreamData)
    @test hasmethod(EGrabber.Query.features, Tuple{})
    @test hasmethod(EGrabber.Action.declare_integer, Tuple{})
    @test EGrabber._EVENT_ORDER == [
        :NewBufferData,
        :IoToolboxData,
        :CicData,
        :DataStreamData,
        :CxpInterfaceData,
        :DeviceErrorData,
        :CxpDeviceData,
        :RemoteDeviceData,
    ]
    @test EGrabber._event_symbol("NewBufferData") == :NewBufferData
    @test EGrabber._event_symbol(EGrabber.NewBufferData) == :NewBufferData
    @test_throws ArgumentError EGrabber._event_symbol(1)
end

@testset "Borrowed data-stream events" begin
    native = EGrabber.LibEGrabber.Euresys_DataStreamData_s(ntuple(_ -> UInt8(0), 24))
    storage = Ref(native)
    pointer = Base.unsafe_convert(Ptr{EGrabber.LibEGrabber.Euresys_DataStreamData_s}, storage)
    unsafe_store!(pointer.timestamp, UInt64(1234))
    unsafe_store!(pointer.numid, UInt32(EGrabber.EVENT_DATA_NUMID_DATASTREAM_START_OF_CAMERA_READOUT))
    unsafe_store!(pointer.context1, UInt32(11))
    unsafe_store!(pointer.context2, UInt32(12))
    unsafe_store!(pointer.context3, UInt32(13))
    event = EGrabber.BorrowedDataStreamData(storage[])
    @test event.timestamp == 1234
    @test event.numid == EGrabber.EVENT_DATA_NUMID_DATASTREAM_START_OF_CAMERA_READOUT
    @test event.context1 == 11
    @test event.context2 == 12
    @test event.context3 == 13
end

@testset "Callback models" begin
    @test EGrabber.CallbackOnDemand <: EGrabber.AbstractCallbackModel
    @test EGrabber.CallbackSingleThread <: EGrabber.AbstractCallbackModel
    @test EGrabber._callback_handle_type(EGrabber.CallbackOnDemand) ===
          EGrabber.LibEGrabber.Eur_EGrabber_CallbackOnDemand
    @test EGrabber._callback_handle_type(EGrabber.CallbackSingleThread) ===
          EGrabber.LibEGrabber.Eur_EGrabber_CallbackSingleThread

    registration = EGrabber.NewBufferCallbackRegistration(nothing, identity, nothing)
    @test isconcretetype(typeof(registration))
    @test EGrabber._newbuffer_callback_pointer(registration) != C_NULL
end

@testset "Errors" begin
    @test EGrabber._format_message("value {0}, other {1}", Any[3, "x"]) == "value 3, other x"
    @test EGrabber._format_message("{} + {}", Any[1, 2]) == "1 + 2"
    @test EGrabber._format_message("missing {2}", Any[1]) == "missing {2}"

    err = EGrabber.GenapiError("GenApi failed", Int32(7), Any["parameter"])
    @test sprint(showerror, err) == "GenApi failed"
    @test err.code == 7
    @test err.parameters == Any["parameter"]
end

@testset "Camera Link serial helpers" begin
    bytes = EGrabber.ClSerial._latin1_bytes("Aÿ")
    @test bytes == UInt8[0x41, 0xff]
    @test EGrabber.ClSerial._latin1_string(bytes) == "Aÿ"
    @test EGrabber.ClSerial._trim_nul(UInt8[0x41, 0x00, 0x42], 3) == UInt8[0x41]
    @test_throws ArgumentError EGrabber.ClSerial._latin1_bytes("λ")
    @test EGrabber.ClSerial.GetErrorMessage(EGrabber.ClSerial.CL_ERR_TIMEOUT) ==
          "Operation not completed within specified timeout period."
    @test EGrabber.ClSerial.GetErrorMessage(-123456) == "Unknown error."
end

@testset "Image conversion values" begin
    pixels = zeros(UInt8, 16)
    input = EGrabber.ImageConvertInput(
        4,
        4,
        pixels,
        "Mono8";
        buffer_size=length(pixels),
        line_pitch=4,
    )
    GC.@preserve input begin
        @test input.format == "Mono8"
        @test input.owner === pixels
        @test unsafe_string(input.value.format) == "Mono8"
        @test input.value.width == 4
        @test input.value.height == 4
        @test input.value.version == 1
        @test input.buffer_size_ref[] == 16
        @test input.line_pitch_ref[] == 4

        output = EGrabber.ImageConvertOutput(
            4,
            4,
            pixels,
            "Mono8",
            EGrabber.IMAGE_CONVERT_OUTPUT_CONFIG_DEFAULT,
            EGrabber.IMAGE_CONVERT_OUTPUT_OPERATION_COPY;
            size=length(pixels),
        )
        @test output.format == "Mono8"
        @test output.owner === pixels
        @test unsafe_string(output.value.format) == "Mono8"
        @test output.value.version == 1
        @test output.size_ref[] == 16
    end

    ptr = Ptr{Cvoid}(UInt(0x10))
    raw_input = EGrabber.ImageConvertInput(1, 1, ptr, "Mono8")
    @test raw_input.value.pixels == ptr
    @test raw_input.owner === nothing

    roi = EGrabber.image_convert_roi(width=2, height=3, in_offset_x=4, out_offset_y=5)
    @test (roi.width, roi.height, roi.inOffsetX, roi.outOffsetY) == (2, 3, 4, 5)
end

@testset "Library path resolution" begin
    mktempdir() do dir
        withenv("EURESYS_EGRABBER_LIB64" => dir) do
            @test EGrabber.egrabber_lib_path() == joinpath(dir, EGrabber._default_libname)
        end
        library = joinpath(dir, EGrabber._default_libname)
        withenv("EURESYS_EGRABBER_LIB64" => library) do
            @test EGrabber.egrabber_lib_path() == library
        end
    end
end

@testset "Memory validation" begin
    @test EGrabber.UserMemory <: EGrabber.AbstractEGrabberMemory
    @test hasmethod(EGrabber.UserMemory, Tuple{DenseVector{UInt8}})
    @test_throws ArgumentError EGrabber.UserMemory(UInt8[])

    mutable struct BufferIdentity
        index::Int
    end
    identity = BufferIdentity(17)
    data_pointer, data_owner = EGrabber._prepare_user_data(identity)
    memory = EGrabber.UserMemory(
        Ptr{EGrabber.LibEGrabber.Eur_UserMemory_s}(C_NULL),
        UInt8[],
        identity,
        0,
        data_pointer,
        data_owner,
    )
    @test all(isconcretetype, fieldtypes(typeof(memory)))
    GC.gc()
    @test @inferred(EGrabber.get_user_data(memory)) === identity
    @test @inferred(EGrabber.get_user_data(memory, BufferIdentity)) === identity
    @test @inferred(EGrabber._load_user_data(data_pointer, BufferIdentity)) === identity
    identity.index = 23
    @test EGrabber.get_user_data(memory).index == 23
    @test_throws ArgumentError EGrabber.get_user_data(memory, Vector{UInt8})
    @test_throws ArgumentError EGrabber._load_user_data(data_pointer, AbstractVector)
    @test_throws ArgumentError EGrabber._load_user_data(C_NULL, BufferIdentity)

    no_data = EGrabber.UserMemory(
        Ptr{EGrabber.LibEGrabber.Eur_UserMemory_s}(C_NULL),
        UInt8[],
        nothing,
        0,
        C_NULL,
        nothing,
    )
    @test all(isconcretetype, fieldtypes(typeof(no_data)))
    @test_throws ArgumentError EGrabber.get_user_data(no_data)

    @test EGrabber.DmaBufMemory <: EGrabber.AbstractEGrabberMemory
    @test hasmethod(EGrabber.DmaBufMemory, Tuple{Int,Int})
    @test_throws ArgumentError EGrabber.NvidiaRdmaMemory(C_NULL, 4096)
    @test_throws ArgumentError EGrabber.NvidiaRdmaMemory(Ptr{Cvoid}(1), 0)
    if Sys.islinux()
        @test_throws ArgumentError EGrabber.DmaBufMemory(-1, 4096)
        @test_throws ArgumentError EGrabber.DmaBufMemory(0, 0)
        @test_throws ArgumentError EGrabber.DmaBufMemory(0, 4096, -1)
    else
        @test_throws ArgumentError EGrabber.DmaBufMemory(0, 4096)
    end
end

@testset "Buffer information accessors" begin
    native = Ref(EGrabber.LibEGrabber.cBufferInfo_s(ntuple(_ -> UInt8(0), 64)))
    GC.@preserve native begin
        pointer = Base.unsafe_convert(Ptr{EGrabber.LibEGrabber.cBufferInfo_s}, native)
        unsafe_store!(pointer.base, Ptr{Cvoid}(UInt(0x1000)))
        unsafe_store!(pointer.size, Csize_t(8192))
        unsafe_store!(pointer.linePitch, Csize_t(256))
        unsafe_store!(pointer.width, Csize_t(128))
        unsafe_store!(pointer.deliveredHeight, Csize_t(32))
        unsafe_store!(pointer.bitsPerPixel, UInt32(16))
    end
    view = EGrabber.BufferInfoView(
        native,
        Ref{EGrabber.LibEGrabber.Eur_BufferInfo}(C_NULL),
        "Mono16",
    )
    info = EGrabber.BufferInfo(native[], "Mono16")

    for value in (view, info)
        @test EGrabber.buffer_ptr(value) == Ptr{Cvoid}(UInt(0x1000))
        @test EGrabber.buffer_size(value) == 8192
        @test EGrabber.buffer_line_pitch(value) == 256
        @test EGrabber.buffer_width(value) == 128
        @test EGrabber.buffer_delivered_height(value) == 32
        @test EGrabber.buffer_bits_per_pixel(value) == 16
        @test EGrabber.buffer_pixel_format(value) == "Mono16"
    end
end

@testset "Idempotent close without an SDK" begin
    gentl = EGrabber.EGenTL(convert(EGrabber.LibEGrabber.Eur_EGenTL, C_NULL))
    discovery = EGrabber.EGrabberDiscovery(
        convert(EGrabber.LibEGrabber.Eur_EGrabberDiscovery, C_NULL),
        gentl,
    )
    info = EGrabber.EGrabberInfo(convert(EGrabber.LibEGrabber.Eur_EGrabberInfo, C_NULL), gentl)
    range = EGrabber.BufferIndexRange(convert(EGrabber.LibEGrabber.Eur_BufferIndexRange, C_NULL))

    @test_throws ArgumentError EGrabber.EGrabberCameraInfo(discovery, 0)
    @test_throws ArgumentError EGrabber.EGrabberCameraInfo(discovery, 1; stream_index=0)
    @test :egrabbers in propertynames(discovery)
    @test :interface_id in propertynames(info)

    for object in (range, info, discovery, gentl)
        @test close(object) === nothing
        @test close(object) === nothing
    end
end
