using EGrabber

EGrabber.init_library_path!()

inv = EGrabber.inventory()
println("interfaces: ", length(inv.interfaces))
for (i, iface) in enumerate(inv.interfaces)
    println("  [", i, "] ", iface.interface_id, " / ", iface.device_id, " / ", iface.stream_id)
end

for (i, entry) in enumerate(inv.devices)
    devs = entry.devices
    streams = entry.streams
    println("interface ", i, " devices: ", length(devs))
    for (j, dev) in enumerate(devs)
        println("  device ", j, ": ", dev.device_model, " (", dev.device_vendor, ") id=", dev.device_id)
        s = streams[j]
        println("    streams: ", length(s))
        for (k, st) in enumerate(s)
            println("      stream ", k, ": ", st.stream_id)
        end
    end
end
