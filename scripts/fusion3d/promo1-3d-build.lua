-- WGEC Promo 1 Fusion 3D layer setup: one Fusion 3D comp per layer (ImagePlane3D + Camera3D + Merge3D + Renderer3D),
-- identical lateral camera truck on all three, layers at different Z depths.
-- Works with: DaVinci Resolve Studio 21.x, Preferences > System > General > External scripting using = Local.
-- Run: fuscript -l lua <this file>  (see README). Resolve must be open on the project.
local TL_NAME = "REBUILD-REV4-3D-TRUCK-1080"  -- the timeline to build on (V1 storm, V2 midfield, V3 demon/wing); each clip must have a clean Fusion comp (MediaIn1 + MediaOut1 only)
local r=Resolve() local p=r:GetProjectManager():GetCurrentProject() local tl=p:GetCurrentTimeline()
if tl:GetName()~=TL_NAME then print("ABORT "..tl:GetName()) return end
local TANH=0.16968*16/9   -- default Camera3D: vertical AoV 19.264 deg, 16:9 gate
local function fill(D) return 2*D*0.169714*16/9 end
local A=0.015  -- camera truck half-travel (world units); front plane total shift = 0.03/fill(2) = 2.49% of width
local function keys(tool,inp,lo,hi)
  tool:AddModifier(inp,"BezierSpline")
  local sp=tool[inp]:GetConnectedOutput():GetTool()
  sp:SetKeyFrames({[0]={lo,RH={60,lo}},[180]={hi,LH={120,hi},RH={240,hi}},[360]={lo,LH={300,lo}}},true)
  return sp
end
local function plane(comp,name,src,Z,S,Y,x)
  local ip=comp:AddTool("ImagePlane3D",x,1)
  ip:SetAttrs({TOOLS_Name=name})
  if src then ip:ConnectInput("MaterialInput",src) end
  ip:SetInput("Transform3DOp.Translate.Z",Z)
  ip:SetInput("Transform3DOp.Translate.Y",Y or 0)
  ip:SetInput("Transform3DOp.Scale.X",S)
  return ip
end
local ff=tl:GetItemListInTrack("video",1)[1]:GetFusionCompByIndex(1):GetPrefs("Comp.FrameFormat")
print("COMP FRAMEFORMAT "..tostring(ff.Width).."x"..tostring(ff.Height).." rate "..tostring(ff.Rate))
local function setup(track,label)
  local it=tl:GetItemListInTrack("video",track)[1]
  local comp=it:GetFusionCompCount()>0 and it:GetFusionCompByIndex(1) or it:AddFusionComp()
  local names={} for _,t in pairs(comp:GetToolList(false)) do if t.ID~="AudioDisplay" then names[#names+1]=t.Name end end
  if #names~=2 then print("ABORT V"..track.." comp not clean: "..table.concat(names,",")) return nil end
  local mi=comp:FindTool("MediaIn1") local mo=comp:FindTool("MediaOut1")
  return comp,mi,mo,it
end
local function finish(comp,planes,mo,label)
  local cam=comp:AddTool("Camera3D",6,3) cam:SetAttrs({TOOLS_Name="CAM_TRUCK"})
  keys(cam,"Transform3DOp.Translate.X",-A,A)
  cam:SetInput("Comments","Lateral truck X -0.015 -> +0.015 (f180) -> -0.015 (f360), flat Bezier handles = eased ends, loops. Identical in V1/V2/V3 comps. WGEC Promo 1 build, 2026-12-03")
  local m=comp:AddTool("Merge3D",8,1) m:SetAttrs({TOOLS_Name="MERGE3D_"..label})
  for i,pl in ipairs(planes) do m:ConnectInput("SceneInput"..i,pl) end
  m:ConnectInput("SceneInput"..(#planes+1),cam)
  local rd=comp:AddTool("Renderer3D",10,1) rd:SetAttrs({TOOLS_Name="RENDER3D_"..label})
  rd:SetInput("UseFrameFormatSettings",0) rd:SetInput("Width",1920) rd:SetInput("Height",1080)
  rd:ConnectInput("SceneInput",m)
  mo:ConnectInput("Input",rd)
  for _,t in ipairs({0,45,90,180,270,359,360}) do io.write(string.format("  camX f%d=%.6f",t,cam:GetInput("Transform3DOp.Translate.X",t))) end print("")
end
-- V1 STORM
do local comp,mi,mo=setup(1,"STORM") if not comp then return end
  comp:Lock()
  local S=fill(10)*1.012 local Y=0.32*(2*10*0.169714)
  local ip=plane(comp,"PLANE_STORM_Zm10",mi,-10,S,Y,3)
  ip:SetInput("Comments","Storm Z-10, scale fill*1.012, raised 0.32 frame-heights so the bright horizon band sits behind the castle ridgeline")
  finish(comp,{ip},mo,"STORM") comp:Unlock()
  print(string.format("V1 STORM Z=-10 S=%.4f Y=%.4f",S,Y)) end
-- V2 MIDFIELD + FOG + TITLE SLOT
do local comp,mi,mo=setup(2,"MID") if not comp then return end
  comp:Lock()
  local S=fill(6)*1.015
  local ip=plane(comp,"PLANE_MIDFIELD_Zm6",mi,-6,S,0,3)
  -- fog: FastNoise transparent->cool grey, limited to a soft low band by a rectangle mask
  local fn=comp:AddTool("FastNoise",1,4) fn:SetAttrs({TOOLS_Name="FOG_NOISE"})
  local rc=comp:AddTool("RectangleMask",1,5) rc:SetAttrs({TOOLS_Name="FOG_BAND"})
  rc:SetInput("UseFrameFormatSettings",0) rc:SetInput("MaskWidth",1920) rc:SetInput("MaskHeight",1080)
  fn:SetInput("UseFrameFormatSettings",0) fn:SetInput("Width",1920) fn:SetInput("Height",1080)
  fn:SetInput("Detail",4) fn:SetInput("Contrast",1.6) fn:SetInput("LockXY",0) fn:SetInput("XScale",1.2) fn:SetInput("YScale",5)
  fn:SetInput("Color2Red",0.17) fn:SetInput("Color2Green",0.19) fn:SetInput("Color2Blue",0.22) fn:SetInput("Color2Alpha",0.25)
  rc:SetInput("Center",{0.5,0.70}) rc:SetInput("Width",1.4) rc:SetInput("Height",0.10) rc:SetInput("SoftEdge",0.09)
  fn:ConnectInput("EffectMask",rc)
  local fogS=fill(5)*1.10
  local fp=plane(comp,"PLANE_FOG_Zm5",fn,-5,fogS,0,4)
  keys(fp,"Transform3DOp.Translate.X",0,0.06)
  local bg=comp:AddTool("Background",1,6) bg:SetAttrs({TOOLS_Name="TITLE_SLOT_EMPTY"}) bg:SetInput("TopLeftAlpha",0) bg:SetInput("UseFrameFormatSettings",0) bg:SetInput("Width",1920) bg:SetInput("Height",1080)
  bg:SetInput("TopLeftRed",0) bg:SetInput("TopLeftGreen",0) bg:SetInput("TopLeftBlue",0)
  local tp=plane(comp,"PLANE_TITLE_SLOT_Zm4",bg,-4,fill(4)*1.02,0,5)
  tp:SetInput("Comments","Empty title slot Z-4, scale fill*1.02. Feed the title into this plane (or copy it into a V-track comp between V2 and V3).")
  comp:SetData("chisel_fog",1)
  finish(comp,{ip,fp,tp},mo,"MID") comp:Unlock()
  print(string.format("V2 MID Z=-6 S=%.4f | FOG Z=-5 S=%.4f | TITLE Z=-4 S=%.4f",S,fogS,fill(4)*1.02)) end
-- V3 DEMON
do local comp,mi,mo=setup(3,"DEMON") if not comp then return end
  comp:Lock()
  local S=fill(2)*1.032
  local ip=plane(comp,"PLANE_DEMON_WING_Zm2",mi,-2,S,0,3)
  finish(comp,{ip},mo,"DEMON") comp:Unlock()
  print(string.format("V3 DEMON Z=-2 S=%.4f",S)) end
print("BUILD DONE")
