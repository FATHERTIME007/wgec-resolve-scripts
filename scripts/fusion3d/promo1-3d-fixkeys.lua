-- Re-keys the camera truck (and the fog plane drift on V2) with flat, eased Bezier handles. Run after promo1-3d-build.lua.
-- Works with: DaVinci Resolve Studio 21.x, Preferences > System > General > External scripting using = Local.
-- Run: fuscript -l lua <this file>  (see README). Resolve must be open on the project.
local TL_NAME = "REBUILD-REV4-3D-TRUCK-1080"
local r=Resolve() local p=r:GetProjectManager():GetCurrentProject() local tl=p:GetCurrentTimeline()
if tl:GetName()~=TL_NAME then print("ABORT "..tl:GetName()) return end
local function rekey(tool,inp,lo,hi)
  local sp=tool[inp]:GetConnectedOutput():GetTool()
  sp:SetKeyFrames({[0]={lo,RH={60,0}},[180]={hi,LH={-60,0},RH={60,0}},[360]={lo,LH={-60,0}}},true)
  local s="" for _,t in ipairs({0,1,45,90,135,179,180,181,270,358,359,360}) do s=s..string.format(" f%d=%.7f",t,tool:GetInput(inp,t)) end
  print(tool.Name.." "..inp..s)
end
for tr=1,3 do
  local comp=tl:GetItemListInTrack("video",tr)[1]:GetFusionCompByIndex(1)
  comp:Lock()
  rekey(comp:FindTool("CAM_TRUCK"),"Transform3DOp.Translate.X",-0.015,0.015)
  if tr==2 then rekey(comp:FindTool("PLANE_FOG_Zm5"),"Transform3DOp.Translate.X",0,0.06) end
  comp:Unlock()
end
