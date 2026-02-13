using EGrabber

EGrabber.init_library_path!()

gentl = EGenTL()
discovery = EGrabberDiscovery(gentl)
discover!(discovery)

println("egrabbers: ", length(discovery.egrabbers))
println("cameras: ", length(discovery.cameras))

if length(discovery.egrabbers) > 0
    info = discovery.egrabbers[1]
    println("first grabber: ", info.interfaceID, "/", info.deviceID, "/", info.streamID)
    grabber = EGrabber.EGrabber(info)
    realloc_buffers(grabber, 3)
    start!(grabber)
    buf = Buffer(grabber)
    view = BufferInfoView()
    buffer_info!(view, buf)
    println("buffer size: ", buffer_size(view))
    EGrabber.push!(buf)
    stop!(grabber)
end
