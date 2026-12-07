-- WGEC: add two overlay (watermark / logo) tracks above all existing video tracks of a timeline.
-- Safe by design: MODE="dry" only reads and reports. MODE="apply" first duplicates the timeline as a backup, then
-- imports the two RGBA PNGs, adds two video tracks, covers the whole timeline with each overlay (Opacity 75, Normal), reads back, saves.
-- Aborts if the timeline is not 1920x1080 or the backup name already exists.
-- Works with: DaVinci Resolve Studio 21.x, Preferences > System > General > External scripting using = Local.
-- Run: fuscript -l lua <this file>  (see README). Resolve must be open on the project.
-- ===== EDIT THESE before running =====
local DIR      = [[<SET-ME: folder holding the two overlay PNGs, ending in a backslash; a log file is written here>]]
local MODE     = "dry"                       -- "dry" first, then "apply"
local TLNAME   = "<SET-ME: timeline name>"
local FILE1, TRACK1 = "overlay-1-1080-RGBA.png", "OVERLAY-1"
local FILE2, TRACK2 = "overlay-2-1080-RGBA.png", "OVERLAY-2"
local SUFFIX   = "-PRE-OVERLAY-BACKUP"       -- appended to the backup timeline name
-- ======================================
assert(not DIR:find("SET%-ME") and not TLNAME:find("SET%-ME"), "Edit the settings at the top of this script first.")
local out = {}
local function P(s) out[#out+1] = tostring(s); print(tostring(s)) end
local function flush()
  local f = io.open(DIR .. "overlay-tracks.log", "a")
  if f then f:write("---- " .. os.date("!%Y-%m-%dT%H:%M:%SZ") .. "\n" .. table.concat(out, "\n") .. "\n"); f:close() end
end
P("MODE=" .. MODE .. " TIMELINE=" .. TLNAME)
local function finish(msg) P(msg); flush() end
local r = Resolve()
if not r then return finish("NO_RESOLVE (stop: do not retry blindly)") end
local pm = r:GetProjectManager()
local proj = pm:GetCurrentProject()
if not proj then return finish("NO_CURRENT_PROJECT") end
P("PROJECT=" .. tostring(proj:GetName()) .. " PAGE=" .. tostring(r:GetCurrentPage()))
local W, H, FPS = proj:GetSetting("timelineResolutionWidth"), proj:GetSetting("timelineResolutionHeight"), tonumber(proj:GetSetting("timelineFrameRate"))
P("PROJECT_RES=" .. tostring(W) .. "x" .. tostring(H) .. " fps=" .. tostring(FPS))
-- find target timeline
local target
local n = proj:GetTimelineCount() or 0
for i = 1, n do
  local tl = proj:GetTimelineByIndex(i)
  if tl and tl:GetName() == TLNAME then target = tl end
end
if not target then return finish("TARGET_TIMELINE_NOT_FOUND") end
local cur = proj:GetCurrentTimeline()
local origCur = cur
if not cur or cur:GetName() ~= TLNAME then
  P("current timeline is " .. tostring(cur and cur:GetName()) .. "; switching")
  if MODE ~= "apply" then P("(dry: would switch)") else proj:SetCurrentTimeline(target) end
end
local tl = target
local tw, th = tl:GetSetting("timelineResolutionWidth"), tl:GetSetting("timelineResolutionHeight")
local startF, endF = tl:GetStartFrame(), tl:GetEndFrame()
local nV, nA = tl:GetTrackCount("video"), tl:GetTrackCount("audio")
local dur = endF - startF
P(string.format("TL_RES=%sx%s start=%d end=%d dur=%d V=%d A=%d", tostring(tw), tostring(th), startF, endF, dur, nV, nA))
for t = 1, nV do
  local items = tl:GetItemListInTrack("video", t) or {}
  local last = 0
  for _, it in ipairs(items) do if it:GetEnd() > last then last = it:GetEnd() end end
  P(string.format("EXISTING video track %d name=%s clips=%d lastEnd=%d", t, tostring(tl:GetTrackName("video", t)), #items, last))
end
if tostring(tw) ~= "1920" or tostring(th) ~= "1080" then return finish("ABORT: timeline is not 1920x1080 (placement would be wrong)") end
if MODE ~= "apply" then return finish("DRY RUN DONE: no changes made. Planned: duplicate as " .. TLNAME .. SUFFIX .. ", add video tracks " .. (nV+1) .. " (" .. TRACK1 .. ") and " .. (nV+2) .. " (" .. TRACK2 .. "), each clip " .. dur .. " frames from " .. startF) end

-- 1. backup duplicate
local dupName = TLNAME .. SUFFIX
local dupExists = false
for i = 1, proj:GetTimelineCount() do local x = proj:GetTimelineByIndex(i); if x and x:GetName() == dupName then dupExists = true end end
if dupExists then return finish("ABORT: backup timeline name already exists: " .. dupName) end
local dup = tl:DuplicateTimeline(dupName)
P("BACKUP=" .. tostring(dup and dup:GetName()))
if not dup then return finish("ABORT: DuplicateTimeline failed; nothing else changed") end
proj:SetCurrentTimeline(tl)
tl = proj:GetCurrentTimeline()
if tl:GetName() ~= TLNAME then return finish("ABORT: could not return to original timeline after backup") end

-- 2. media pool
local mp = proj:GetMediaPool()
local root = mp:GetRootFolder()
local bin
for _, sf in ipairs(root:GetSubFolderList() or {}) do if sf:GetName() == "WATERMARKS" then bin = sf end end
if not bin then bin = mp:AddSubFolder(root, "WATERMARKS") end
mp:SetCurrentFolder(bin)
local items = mp:ImportMedia({DIR .. FILE1, DIR .. FILE2})
if not items or #items < 2 then return finish("ABORT: ImportMedia failed (backup exists: " .. dupName .. ")") end
local byName = {}
for _, it in ipairs(items) do byName[it:GetName()] = it; P("IMPORTED " .. it:GetName() .. " Frames=" .. tostring(it:GetClipProperty("Frames")) .. " Dur=" .. tostring(it:GetClipProperty("Duration")) .. " Res=" .. tostring(it:GetClipProperty("Resolution"))) end
local specs = {
  {name = FILE1, track = TRACK1},
  {name = FILE2, track = TRACK2},
}
for k, s in ipairs(specs) do
  local item = byName[s.name]
  if not item then return finish("ABORT: media item missing " .. s.name) end
  local ok = tl:AddTrack("video")
  local idx = tl:GetTrackCount("video")
  P("ADDTRACK " .. tostring(ok) .. " -> video track " .. idx)
  if idx ~= nV + k then return finish("ABORT: unexpected track index " .. idx) end
  pcall(function() tl:SetTrackName("video", idx, s.track) end)
  local res = mp:AppendToTimeline({{mediaPoolItem = item, startFrame = 0, endFrame = dur - 1, mediaType = 1, trackIndex = idx, recordFrame = startF}})
  local placed = tl:GetItemListInTrack("video", idx) or {}
  local covered = 0
  for _, it in ipairs(placed) do covered = math.max(covered, it:GetEnd() - startF) end
  P(string.format("APPEND %s -> track %d clips=%d covered=%d of %d", s.name, idx, #placed, covered, dur))
  -- fallback: chain more clips if a still was capped
  local guard = 0
  while covered < dur and guard < 40 and #placed > 0 do
    local chunk = math.min(dur - covered, math.max(1, placed[1]:GetDuration()))
    mp:AppendToTimeline({{mediaPoolItem = item, startFrame = 0, endFrame = chunk - 1, mediaType = 1, trackIndex = idx, recordFrame = startF + covered}})
    placed = tl:GetItemListInTrack("video", idx) or {}
    local c2 = 0
    for _, it in ipairs(placed) do c2 = math.max(c2, it:GetEnd() - startF) end
    if c2 <= covered then break end
    covered = c2; guard = guard + 1
  end
  P(string.format("FINAL track %d clips=%d covered=%d of %d", idx, #placed, covered, dur))
  for _, it in ipairs(placed) do
    local a = it:SetProperty("Opacity", 75.0)
    local b = it:SetProperty("CompositeMode", 0)
    P(string.format("  clip %s start=%d end=%d opacitySet=%s compositeSet=%s", it:GetName(), it:GetStart(), it:GetEnd(), tostring(a), tostring(b)))
  end
end
-- readback
P("READBACK video tracks=" .. tl:GetTrackCount("video"))
for t = nV + 1, tl:GetTrackCount("video") do
  local arr = tl:GetItemListInTrack("video", t) or {}
  for _, it in ipairs(arr) do
    P(string.format("RB track %d name=%s clip=%s start=%d end=%d dur=%d opacity=%s comp=%s zoom=%s pos=%s,%s", t, tostring(tl:GetTrackName("video", t)), it:GetName(), it:GetStart(), it:GetEnd(), it:GetDuration(), tostring(it:GetProperty("Opacity")), tostring(it:GetProperty("CompositeMode")), tostring(it:GetProperty("ZoomX")), tostring(it:GetProperty("Pan")), tostring(it:GetProperty("Tilt"))))
  end
end
P("TL_AFTER start=" .. tl:GetStartFrame() .. " end=" .. tl:GetEndFrame())
P("SAVE=" .. tostring(pm:SaveProject()))
finish("APPLY DONE")
