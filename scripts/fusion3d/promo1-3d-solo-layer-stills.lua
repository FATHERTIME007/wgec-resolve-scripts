-- Solos each of the three video tracks in turn, exports a JPG still at frame 0 and frame 180, then re-enables all tracks.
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
  bmd.wait(2.0) print(TC, name, p:ExportCurrentFrameAsStill(D..name))
end
for solo=1,3 do
  for t=1,3 do tl:SetTrackEnable("video",t,t==solo) end bmd.wait(1)
  go("01:00:00:00","L"..solo.."-F000.jpg") go("01:00:07:12","L"..solo.."-F180.jpg")
end
for t=1,3 do tl:SetTrackEnable("video",t,true) end
local s="" for t=1,3 do s=s..tostring(tl:GetIsTrackEnabled("video",t)).." " end print("tracks restored: "..s)
