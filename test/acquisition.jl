function completion_step!(view, event, buffer, grabber)
    pop!(grabber, event; timeout=UInt64(5000))
    bind!(buffer, grabber, event)
    buffer_info!(view, buffer; copy_pixel_format=false)
    result = (pointer=buffer_ptr(view), size=buffer_size(view))
    push!(buffer)
    return result
end

mutable struct CallbackAcquisitionProbe{BufferType<:Buffer}
    completed::Threads.Atomic{Int}
    buffer::BufferType
    info::BufferInfoView
    pointer::Ptr{Cvoid}
    size::Int
    allocations::Int
end

function callback_acquisition_body!(grabber, event, probe::CallbackAcquisitionProbe)
    bind!(probe.buffer, grabber, event)
    buffer_info!(probe.info, probe.buffer; copy_pixel_format=false)
    probe.pointer = buffer_ptr(probe.info)
    probe.size = buffer_size(probe.info)
    push!(probe.buffer)
    return nothing
end

function callback_acquisition_step!(grabber, event, probe::CallbackAcquisitionProbe)
    if probe.completed[] == 3
        probe.allocations = @allocated callback_acquisition_body!(grabber, event, probe)
    else
        callback_acquisition_body!(grabber, event, probe)
    end
    Threads.atomic_add!(probe.completed, 1)
    return nothing
end

mutable struct OnDemandAcquisitionProbe{BufferType<:Buffer}
    completed::Int
    buffer::BufferType
    info::BufferInfoView
end

function on_demand_acquisition_step!(grabber, event, probe::OnDemandAcquisitionProbe)
    bind!(probe.buffer, grabber, event)
    buffer_info!(probe.info, probe.buffer; copy_pixel_format=false)
    push!(probe.buffer)
    probe.completed += 1
    return nothing
end

@testset "SDK-thread frame acquisition" begin
    EGrabber.EGenTL() do gentl
        EGrabber.EGrabberDiscovery(gentl) do discovery
            EGrabber.discover!(discovery)
            isempty(discovery.egrabbers) && error("No local eGrabber data stream detected")

            info = discovery.egrabbers[1]
            grabber = buffers = probe = nothing
            registered = enabled = started = false
            try
                grabber = EGrabber.Grabber(
                    info;
                    callback_model=EGrabber.CallbackSingleThread,
                )
                @test EGrabber.callback_model(grabber) === EGrabber.CallbackSingleThread
                buffers = realloc_buffers(grabber, 4)
                probe = CallbackAcquisitionProbe(
                    Threads.Atomic{Int}(0),
                    Buffer(grabber; acquire=false),
                    BufferInfoView(),
                    C_NULL,
                    0,
                    -1,
                )
                register_callback(
                    grabber,
                    NewBufferData,
                    callback_acquisition_step!;
                    context=probe,
                )
                registered = true
                enable_event(grabber, NewBufferData)
                enabled = true
                start!(grabber; frame_count=UInt64(8))
                started = true

                deadline = time() + 10
                while probe.completed[] < 8 && time() < deadline
                    check_callback_error(grabber, NewBufferData)
                    sleep(0.001)
                end
                check_callback_error(grabber, NewBufferData)
                @test probe.completed[] == 8
                @test probe.pointer != C_NULL
                @test probe.size > 0
                @test probe.allocations == 0
            finally
                if started
                    try
                        stop!(grabber)
                    catch
                    end
                end
                if enabled
                    try
                        disable_event(grabber, NewBufferData)
                    catch
                    end
                end
                if registered
                    try
                        register_callback(grabber, NewBufferData, nothing)
                    catch
                    end
                end
                probe === nothing || close(probe.buffer)
                buffers === nothing || close(buffers)
                grabber === nothing || close(grabber)
                close(info)
            end
        end
    end
end

@testset "On-demand frame acquisition" begin
    EGrabber.EGenTL() do gentl
        EGrabber.EGrabberDiscovery(gentl) do discovery
            EGrabber.discover!(discovery)
            isempty(discovery.egrabbers) && error("No local eGrabber data stream detected")

            info = discovery.egrabbers[1]
            grabber = buffers = probe = nothing
            registered = enabled = started = false
            try
                grabber = EGrabber.Grabber(
                    info;
                    callback_model=EGrabber.CallbackOnDemand,
                )
                buffers = realloc_buffers(grabber, 4)
                probe = OnDemandAcquisitionProbe(
                    0,
                    Buffer(grabber; acquire=false),
                    BufferInfoView(),
                )
                register_callback(
                    grabber,
                    NewBufferData,
                    on_demand_acquisition_step!;
                    context=probe,
                )
                registered = true
                enable_event(grabber, NewBufferData)
                enabled = true
                start!(grabber; frame_count=UInt64(8))
                started = true

                while probe.completed < 3
                    try_process_event(grabber)
                end
                while get_pending_event_count(grabber) == 0
                    GC.safepoint()
                end
                @test @allocated(try_process_event(grabber)) == 0
                while probe.completed < 8
                    try_process_event(grabber)
                end
                @test probe.completed == 8
                @test buffer_ptr(probe.info) != C_NULL
            finally
                if started
                    try
                        stop!(grabber)
                    catch
                    end
                end
                if enabled
                    try
                        disable_event(grabber, NewBufferData)
                    catch
                    end
                end
                if registered
                    try
                        register_callback(grabber, NewBufferData, nothing)
                    catch
                    end
                end
                probe === nothing || close(probe.buffer)
                buffers === nothing || close(buffers)
                grabber === nothing || close(grabber)
                close(info)
            end
        end
    end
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
                @test length(buffers) == 3
                @test buffer_index_at(buffers, 0) in buffers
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
