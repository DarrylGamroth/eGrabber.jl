function completion_step!(view, event, buffer, grabber)
    pop!(grabber, event; timeout=UInt64(5000))
    bind!(buffer, grabber, event)
    buffer_info!(view, buffer; copy_pixel_format=false)
    result = (pointer=buffer_ptr(view), size=buffer_size(view))
    push!(buffer)
    return result
end

function completion_allocated_bytes(view, event, buffer, grabber)
    completion_step!(view, event, buffer, grabber)
    return @allocated completion_step!(view, event, buffer, grabber)
end

@testset "Local frame acquisition" begin
    EGrabber.EGenTL() do gentl
        EGrabber.EGrabberDiscovery(gentl) do discovery
            EGrabber.discover!(discovery)
            isempty(discovery.egrabbers) && error("No local eGrabber data stream detected")

            info = discovery.egrabbers[1]
            grabber = nothing
            buffers = nothing
            event = nothing
            buffer = nothing
            started = false
            try
                grabber = EGrabber.Grabber(info)
                @test get_width(grabber) > 0
                @test get_height(grabber) > 0
                expected_format = get_pixel_format(grabber)

                buffers = realloc_buffers(grabber, 3)
                start!(grabber; frame_count=UInt64(6))
                started = true
                event = NewBufferData()
                buffer = Buffer(grabber; nbd=event, acquire=false)
                view = BufferInfoView()

                for frame in 1:3
                    pop!(grabber, event; timeout=UInt64(5000))
                    bind!(buffer, grabber, event)
                    buffer_info!(view, buffer)
                    @test buffer_ptr(view) != C_NULL
                    @test buffer_size(view) > 0
                    @test EGrabber.buffer_line_pitch(view) > 0
                    @test EGrabber.buffer_width(view) > 0
                    @test EGrabber.buffer_delivered_height(view) > 0
                    @test EGrabber.buffer_bits_per_pixel(view) > 0
                    @test buffer_pixel_format(view) == expected_format
                    @test view.ref[].pixelFormat == C_NULL

                    info_copy = buffer_info(buffer)
                    @test buffer_pixel_format(info_copy) == expected_format
                    Base.push!(buffer)
                end

                hot_view = BufferInfoView()
                bytes = completion_allocated_bytes(hot_view, event, buffer, grabber)
                @test bytes == 0
                @test buffer_ptr(hot_view) != C_NULL
                @test buffer_size(hot_view) > 0
                @test buffer_pixel_format(hot_view) == ""

                stop!(grabber)
                started = false
            finally
                if started && grabber !== nothing
                    try
                        stop!(grabber)
                    catch
                    end
                end
                buffer === nothing || close(buffer)
                event === nothing || close(event)
                buffers === nothing || close(buffers)
                grabber === nothing || close(grabber)
                close(info)
            end
        end
    end
end
