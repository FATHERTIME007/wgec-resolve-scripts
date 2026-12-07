-- Renders the timeline to a 1080p24 H.264 MP4 preview in OUT_DIR.
-- Works with: DaVinci Resolve Studio 21.x, Preferences > System > General > External scripting using = Local.
-- Run: fuscript -l lua <this file>  (see README). Resolve must be open on the project.
-- ===== EDIT THESE before running =====
local OUT_DIR = [[<SET-ME: an existing folder for output files, ending in a backslash>]]
local TL_NAME = "REBUILD-REV4-3D-TRUCK-1080"  -- name of the timeline (3 video tracks: V1 storm, V2 midfield, V3 demon/wing)
-- ======================================
assert(not OUT_DIR:find("SET%-ME"), "Edit OUT_DIR at the top of this script first.")
local r=Resolve() local p=r:GetProjectManager():GetCurrentProject() local tl=p:GetCurrentTimeline()
if tl:GetName()~=TL_NAME then print("ABORT "..tl:GetName()) return end
if p:IsRenderingInProgress() then print("ABORT render already running") return end
print("fmt",p:SetCurrentRenderFormatAndCodec("mp4","H264"))
print("set",p:SetRenderSettings({SelectAllFrames=true,TargetDir=(OUT_DIR:gsub("[\\/]+$","")),CustomName="promo1-3d-preview-1080p24",FormatWidth=1920,FormatHeight=1080,FrameRate=24,ExportVideo=true,ExportAudio=false}))
local jid=p:AddRenderJob() print("job",tostring(jid))
print("start",p:StartRendering({jid},false))
bmd.wait(3)
local st=p:GetRenderJobStatus(jid) print("status",st.JobStatus,st.CompletionPercentage)
