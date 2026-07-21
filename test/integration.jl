using Libdl

@testset "eGrabber SDK integration" begin
    handle = EGrabber.load_egrabber()
    try
        @test isfile(Libdl.dlpath(handle))
    finally
        Libdl.dlclose(handle)
    end

    EGrabber.EGenTL() do gentl
        @test EGrabber.gc_get_info(gentl, EGrabber.TL_INFO_VERSION) == EGrabber.EGRABBER_VERSION
        @test EGrabber.image_get_pixel_format(gentl, UInt64(0x01080001)) == "Mono8"
        @test EGrabber.image_get_pixel_format_value(gentl, "Mono8") == 0x01080001
        @test EGrabber.image_get_bytes_per_pixel(gentl, "Mono8") == 1
        @test EGrabber.image_get_bits_per_pixel(gentl, "Mono8") == 8

        EGrabber.EGrabberDiscovery(gentl) do discovery
            EGrabber.discover!(discovery)
            counts = EGrabber.discovery_counts(discovery)
            @test counts.egrabbers >= 0
            @test counts.cameras >= 0
            @test length(discovery.egrabbers) == counts.egrabbers
            @test length(discovery.cameras) == counts.cameras

            if counts.egrabbers > 0
                info = discovery.egrabbers[1]
                try
                    @test info.interface_index >= 1
                    @test info.device_index >= 1
                    @test info.stream_index >= 1
                    @test info.interface_id == info.interfaceID
                    @test info.device_id == info.deviceID
                    @test info.stream_id == info.streamID
                    @test :interface_id in propertynames(info)
                finally
                    close(info)
                end
            end

            interfaces = EGrabber.list_interfaces(discovery)
            if !isempty(interfaces)
                devices = EGrabber.list_devices(discovery, 1)
                if !isempty(devices)
                    streams = EGrabber.list_streams(discovery, 1, 1)
                    @test firstindex(streams) == 1
                end
            end
            @test_throws ArgumentError EGrabber.list_devices(discovery, 0)
            @test_throws ArgumentError EGrabber.list_streams(discovery, 0, 1)
            @test_throws ArgumentError EGrabber.list_streams(discovery, 1, 0)
        end
    end

    counts = EGrabber.discover_counts()
    @test counts.egrabbers >= 0
    @test counts.cameras >= 0
    inventory = EGrabber.inventory()
    @test keys(inventory) == (:interfaces, :devices)

    @test EGrabber.query.features() == "@!features"
    @test EGrabber.action.declare_integer() == "@declare(integer)"

    manufacturer, clserial_version = EGrabber.ClSerial.GetManufacturerInfo()
    @test !isempty(manufacturer)
    @test clserial_version >= EGrabber.ClSerial.CL_DLL_VERSION_NO_VERSION
    @test EGrabber.ClSerial.GetNumSerialPorts() >= 0
end
