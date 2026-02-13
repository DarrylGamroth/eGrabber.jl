using EGrabber

EGrabber.init_library_path!()

gentl = EGenTL()
discovery = EGrabberDiscovery(gentl)
discover!(discovery)

if length(discovery.egrabbers) == 0
    println("no grabbers detected")
    exit()
end

info = discovery.egrabbers[1]
grabber = EGrabber.EGrabber(info)
realloc_buffers(grabber, 3)
start!(grabber)

nbd = NewBufferData()
buf = Buffer(grabber; nbd=nbd)
view = BufferInfoView()

for _ in 1:5
    grab!(buf, grabber)
    buffer_info!(view, buf)
    println("buffer bytes: ", buffer_size(view))
    EGrabber.push!(buf)
end

stop!(grabber)
