-- simple.gg compatibility entry point for existing SimpleHub loaders.
local source=game:HttpGet("https://raw.githubusercontent.com/ryanonthehub/simple.gg/refs/heads/main/simple.gg.luau")
local run,reason=loadstring(source)
assert(run,reason)
return run()
