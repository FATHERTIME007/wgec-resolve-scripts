-- WGEC: build a new 3-track 2D layer stack timeline (V1 storm clouds / V2 midfield / V3 demon) in an existing project.
-- Imports the demon clip, sets Alpha mode = Straight, appends 360 frames from the start of each clip, exports a check still at frame 180, saves.
-- Existing timelines are left untouched. Aborts if the timeline name already exists or the project name is wrong.
-- Works with: DaVinci Resolve Studio 21.x, Preferences > System > General > External scripting using = Local.
-- Run: fuscript -l lua <this file>  (see README). Resolve must be open on the project.
-- Precondition: the project is open, and a media-pool bin named BIN_NAME already holds the storm and midfield clips.
-- ===== EDIT THESE before running =====
local NAME     = "<SET-ME: exact project name>"
local DIR      = [[<SET-ME: folder holding the demon clip, ending in a backslash; the check still is written here too>]]
local BIN_NAME = "LAYERS"                                  -- media-pool bin that holds the storm and midfield clips
local STORM    = "storm-clouds.mp4"                        -- clip name in that bin
local MID      = "midfield-rgba.mov"                       -- clip name in that bin
local MOV      = "demon-rgba-360f-1080p24.mov"             -- file name inside DIR (imported if not already in the bin)
local TLN      = "2D-STACK-1080"                           -- name for the NEW timeline
local STILL    = "2dstack-f180.png"
-- ======================================
assert(not NAME:find("SET%-ME") and not DIR:find("SET%-ME"), "Edit the settings at the top of this script first.")
local r=Resolve(); local pm=r:GetProjectManager(); local p=pm:GetCurrentProject()
if not p or p:GetName()~=NAME then print("FAIL guard cur="..tostring(p and p:GetName())); return end
local mp=p:GetMediaPool(); local root=mp:GetRootFolder()
local bin; for _,s in ipairs(root:GetSubFolderList() or {}) do if s:GetName()==BIN_NAME then bin=s end end
if not bin then print("FAIL bin"); return end
mp:SetCurrentFolder(bin)
local clips={}
for _,c in ipairs(bin:GetClipList() or {}) do clips[c:GetName()]=c end
for i=1,p:GetTimelineCount() do local t=p:GetTimelineByIndex(i); print("EXISTING_TL "..t:GetName()); if t:GetName()==TLN then print("FAIL tl exists"); return end end
local d3=clips[MOV]
if not d3 then local res=mp:ImportMedia({DIR..MOV}); d3=res and res[1] end
if not d3 then print("FAIL import"); return end
print("IMPORT="..d3:GetName())
print("ALPHA="..tostring(d3:SetClipProperty("Alpha mode","Straight")).." now="..tostring(d3:GetClipProperty("Alpha mode")).." frames="..tostring(d3:GetClipProperty("Frames")).." res="..tostring(d3:GetClipProperty("Resolution")))
local cl=clips[STORM]; local mid=clips[MID]
if not (cl and mid) then print("FAIL pool"); return end
local tl=mp:CreateEmptyTimeline(TLN)
if not tl then print("FAIL tl"); return end
p:SetCurrentTimeline(tl)
while tl:GetTrackCount("video")<3 do tl:AddTrack("video") end
local st=tl:GetStartFrame()
for i,it in ipairs({cl,mid,d3}) do print("APPEND V"..i.."="..tostring(mp:AppendToTimeline({{mediaPoolItem=it,startFrame=0,endFrame=360,recordFrame=st,trackIndex=i,mediaType=1}}) and "ok")) end
for v=1,3 do local l=tl:GetItemListInTrack("video",v) or {}; print("V"..v.." n="..#l.." "..tostring(l[1] and l[1]:GetName())) end
r:OpenPage("edit"); print("TC180="..tostring(tl:SetCurrentTimecode("01:00:07:12")))
os.execute("ping -n 4 127.0.0.1 >nul")
print("STILL="..tostring(p:ExportCurrentFrameAsStill(DIR..STILL)))
print("TC0="..tostring(tl:SetCurrentTimecode("01:00:00:00")).." now="..tostring(tl:GetCurrentTimecode()))
print("SAVE="..tostring(pm:SaveProject()))
