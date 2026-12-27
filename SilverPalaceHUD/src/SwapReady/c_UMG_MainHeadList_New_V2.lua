-- Swap Ready: the game's party panel, unchanged (shipped as SwapReady_OrigHeadList), plus the grey portraits.
local List = require("SwapReady_OrigHeadList")
local ok, Swap = pcall(require, "SwapReady_Main")
if ok and type(Swap) == "table" and Swap.Install then
    pcall(Swap.Install, List)
end
return List
