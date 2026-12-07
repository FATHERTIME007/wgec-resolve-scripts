-- Exports PNG stills at frames 0, 1, 180 and 359 of the 360-frame timeline (check frames for the 3D preview).
-- Works with: DaVinci Resolve Studio 21.x, Preferences > System > General > External scripting using = Local.
-- Run: fuscript -l lua <this file>  (see README). Resolve must be open on the project.
-- ===== EDIT THESE before running =====
local OUT_DIR = [[<SET-ME: an existing folder for output files, ending in a backslash>]]
local TL_NAME = "REBUILD-REV4-3D-TRUCK-1080"  -- name of the timeline (3 video tracks: V1 storm, V2 midfield, V3 demon/wing)
-- ======================================
assert(not OUT_DIR:find("SET%-ME"), "Edit OUT_DIR at the top of this script first.")
local r=Resolve() local p=r:GetProjectManager():GetCurrentProject() local tl=p:GetCurrentTimeline()
if tl:GetName()~=TL_NAME then print("ABORT "..tl:GetName()) return end
local D=OUT_DIR
local function go(TC,name)
  tl:SetCurrentTimecode(TC) for i=1,40 do if tl:GetCurrentTimecode()==TC then break end bmd.wait(0.25) end
  bmd.wait(2.0)
  print(TC, tl:GetCurrentTimecode(), p:ExportCurrentFrameAsStill(D..name))
end
go("01:00:00:00","check-F000.png") go("01:00:00:01","check-F001.png") go("01:00:07:12","check-F180.png") go("01:00:14:23","check-F359.png")
