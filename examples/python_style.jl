using EGrabber

# Compatibility aliases preserve the Python wrapper's property spelling.
EGenTL() do gentl
    EGrabberDiscovery(gentl) do discovery
        discover!(discovery)
        println("egrabbers: ", length(discovery.egrabbers))
        println("cameras: ", length(discovery.cameras))

        if !isempty(discovery.egrabbers)
            info = first(discovery.egrabbers)
            try
                println("first grabber: ", info.interfaceID, "/", info.deviceID, "/", info.streamID)
            finally
                close(info)
            end
        end
    end
end
