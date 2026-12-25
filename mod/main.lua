--[[
================================================================================
 Zekrom (捷克罗姆) — The Binding of Isaac: Repentance+
 Requires REPENTOGON.

 0.10.19 merges the 0.10.16-18 work with the portrait rollback, flicker claw
 fallback, shot-speed override fix and CustomHealthAPI battery support.
================================================================================
]]

local mod = RegisterMod("Zekrom", 1)
mod.VERSION = "0.10.19"

-- ============================================================ constants
local ZEKROM_NAME   = "Zekrom"
local BOLT_NAME     = "Fusion Bolt"
local SWING_NAME    = "ZekromSwing"

local ID_BIRTHRIGHT   = 619
local ID_BATTERY      = 63
local TRINKET_BULB    = 100
local ID_BATTERY_PACK = 603
local ID_VOLT         = 647
local ID_CABLES       = 520
local DYNAMIC_MAX_ACTIVES = {
    [286] = true, -- Blank Card
    [489] = true, -- D Infinity
    [263] = true, -- Clear Rune
    [348] = true, -- Placebo
}
local ONE_SHOT_ACTIVES = {
    [585] = true, -- Alabaster Box
    [490] = true, -- Eden's Soul
}
local FAMILIAR_INCUBUS = 80       -- EntityType.ENTITY_FAMILIAR (3), variant 80
local FAMILIAR_TWISTED_PAIR = 235 -- EntityType.ENTITY_FAMILIAR (3), variant 235, subtypes 0/1
local FAMILIAR_SMALL_BLOOD_CLOT = 238
local FAMILIAR_CAINS_EYE = 76
local ID_SPIRIT_SWORD = 579
local ID_LOST_CONTACT = 213
local ID_TECH         = 68
local ID_POP          = 261
local ID_LEAD_PENCIL  = 444
local ID_LOKI_HORNS   = 87
local ID_JACOBS_LADDER = 494
local ID_HEAD_KEEPER = 429
local ID_EYE_GREED   = 450
local ID_MOMS_EYE    = 55
local ID_CAINS_EYE   = 319
local ID_TRISAGION   = 533
local ID_EYE_TUMOR   = 558
local ID_CURSE_EYE   = 316
local TRINKET_FOUND_SOUL = 180
local ID_TAMMYS_HEAD = 38   -- fires a ring of tears on use
local ID_IT_HURTS    = 560  -- fires a ring of tears when hit
-- Neptunus (c597). Not attacking fills a charge bar; attacking spends it to
-- triple the claw's attack rate until the bar runs dry. At 0 charge the claw
-- fires at its normal rate, so there is no downside.
local ID_NEPTUNUS = 597
local NEPTUNE_MAX = 100
local NEPTUNE_GAIN = NEPTUNE_MAX / 30   -- fill in ~1s (30 logic ticks)
local NEPTUNE_DRAIN = NEPTUNE_MAX / 30  -- empty in ~1s while attacking
local NEPTUNE_FIRE_DIVISOR = 3          -- attack rate x3
-- Attack modes that replace the claw's firing; Neptunus has no effect on them.
-- (52/118/168/329/678 already live in HasClawOverride.)
local NEPTUNE_OVERRIDE_IDS = { 68, 114, 229, 316, 394, 579 }
-- Items / trinket that grant raw INVINCIBILITY (the flashing, cannot-shoot
-- state) rather than Book of Shadows' shield. The vanilla skin was replaced
-- with a transparent sheet, which also erased the rainbow tint, so these
-- states have no visual at all now. A shield effect of equal length is granted
-- so the (already restored) glow layer has something to draw.
--   c77 My Little Unicorn   c93 GameKid     c298 Unicorn Stump
--   c299 Taurus             c326 Breath of Life   t8 Game Kid trinket
-- Cards (The Chariot k8) and pills (Power Pill p36 / p45) grant raw
-- invincibility without a collectible effect, so they are caught by the
-- HasInvincibility fallback instead.
local INVINCIBLE_COLLECTIBLES = {
    [77] = true,
    [93] = true,
    [298] = true,
    [299] = true,
    [326] = true,
}
local INVINCIBLE_TRINKET = 8
-- Book of Shadows grants the shield WITHOUT blocking the ability to shoot,
-- which is exactly the property we want to keep on Zekrom.
local SHIELD_EFFECT_ID = 58
local ID_MONSTROS_LUNG = 229
local ID_SOY_MILK     = 330
local ID_ALMOND_MILK  = 561
local ID_PLAYDOUGH_COOKIE = 570
-- Playdough Cookie (c570) rolls one colour per claw, the same way it rolls one
-- colour per tear. Blue (Proptosis range decay) and purple (homing / Brain
-- Worm) have no meaning for an instant melee hit, so they fall through to "no
-- effect" while keeping their slot in the roll.
local COOKIE_NONE      = 1  -- light brown
local COOKIE_POISON    = 2  -- green
local COOKIE_FEAR      = 3  -- yellow
local COOKIE_CHARM     = 4  -- pink
local COOKIE_SLOW      = 5  -- light blue: slow + freeze on kill
local COOKIE_BLUE      = 6  -- dark blue: no effect on a claw
local COOKIE_RED_DMG   = 7  -- red: double damage
local COOKIE_PURPLE    = 8  -- purple: no effect on a claw
local COOKIE_MARK      = 9  -- orange: mark / bait
local COOKIE_FIRE      = 10 -- fire: Fire Mind
local COOKIE_RED_PETRIFY = 11 -- red (alternate outcome): petrify
local COOKIE_COLOR_COUNT = 10

-- Fruit Cake (c418) rolls one random TearFlags value < 84 per claw. Bomb flags
-- are NOT reproduced as bombs: by design they are redirected to the mod's own
-- Ipecac-on-hit blast, so the claw keeps a single explosion code path.
local ID_FRUIT_CAKE = 418
local FRUIT_CAKE_FLAG_MAX = 83
local FRUIT_CAKE_BOMB_FLAGS = {
    [12] = true, -- TEAR_EXPLOSIVE (Ipecac)
    [28] = true, -- TEAR_SAD_BOMB
    [29] = true, -- TEAR_BUTT_BOMB
    [35] = true, -- TEAR_GLITTER_BOMB
    [36] = true, -- TEAR_SCATTER_BOMB
    [37] = true, -- TEAR_STICKY
    [45] = true, -- TEAR_CROSS_BOMB
    [63] = true, -- TEAR_CREEP_TRAIL (Bob's Bladder)
    [72] = true, -- TEAR_BLOOD_BOMB
    [75] = true, -- TEAR_BRIMSTONE_BOMB
    [78] = true, -- TEAR_GHOST_BOMB
}
-- On-hit proc tears are spawned by the claw itself. They must survive the
-- native-tear suppression in OnFireTear, otherwise they are removed on the
-- very frame they exist. Keyed by raw variant so load order cannot matter.
local ONHIT_TEAR_VARIANTS = {
    [48] = true, -- TearVariant.SPORE (Mucormycosis)
    [19] = true, -- TearVariant.EXPLOSIVO
    [26] = true, -- TearVariant.BOOGER (Sinus Infection)
}
-- Tear-replacement items that suppress Ipecac's raw +40 / x0.33 stats.
local IPECAC_STAT_OVERRIDES = {
    [52] = true,  -- Dr. Fetus
    [68] = true,  -- Technology
    [114] = true, -- Mom's Knife
    [118] = true, -- Brimstone
    [168] = true, -- Epic Fetus
    [329] = true, -- Tech X
    [579] = true, -- Spirit Sword
    [678] = true, -- Caesarean Section
}

local ID_IPECAC       = 149
local ID_BRIMSTONE    = 118
local ID_MAW          = 399
local ID_ATHAME       = 408
local ID_HOST_HAT     = 375 -- Host Hat: explosion immunity
local ID_PYROMANIAC   = 223 -- Pyromaniac: explosion immunity + half-heart heal

local ENERGY_MAX      = 99
local BASE_REACH      = 70
local BASE_TEAR_RANGE = 260
local INITIAL_TEAR_RANGE = 140 -- 3.5 panel range
local FLOOR_TEAR_RANGE = 260   -- actual claw range floor: 6.5 panel
local MIN_REACH       = 35 -- +25 hit margin = 60 px (1.5 tiles) final range
local PICKUP_BATTERY  = 90 -- PickupVariant.PICKUP_LIL_BATTERY (all battery pickups)
-- Collect animation for batteries / charged keys. The pickup flies to the
-- owner and shrinks for a few frames instead of vanishing on the spot; the
-- charge is settled when the animation ends so the swing matches the number.
local RUNTIME_COSTUME_FIX = false -- body is rendered from the anm2
local DRAW_ANM2 = "gfx/characters/zekrom_body.anm2"
-- The giant form draws the same animations from a 2x EPX upscale of the body
-- sheet (tools/make_giant_atlas.py), so it samples a denser source instead of
-- pixel-doubling the native cells.
local GIANT_ANM2 = "gfx/characters/zekrom_body_hd.anm2"
local GIANT_SHEET_FACTOR = 2
local GIANT_SCALE = 2.5       -- on-screen size of the body relative to normal
local MEGA_MUSH_ID = 625
local MEGA_RANGE_MULT = 3     -- claw reach while Mega Mush is active
local HAVE_ANIM = {}
for _, d in ipairs({ "Down", "Up", "Left", "Right" }) do
    HAVE_ANIM["Head" .. d] = true
    HAVE_ANIM["Walk" .. d] = true
    HAVE_ANIM["Head" .. d .. "Shoot"] = true
    HAVE_ANIM["Head" .. d .. "ShootB"] = true
    HAVE_ANIM["Head" .. d .. "Charge"] = true
    HAVE_ANIM["Head" .. d .. "ChargeFull"] = true
    HAVE_ANIM["Head" .. d .. "FireStart"] = true
    HAVE_ANIM["Head" .. d .. "Fire"] = true
    HAVE_ANIM["Head" .. d .. "FireEnd"] = true
end
HAVE_ANIM["Hurt"] = true
HAVE_ANIM["Death"] = true
HAVE_ANIM["Dead"] = true
HAVE_ANIM["WakeUp"] = true

-- ============================================================ globals (resolved at runtime)
local playerType   = nil
local boltId       = 0
local swingVariant = 0

mod.energy        = {}   -- [controller] = energy
mod.tearVolley    = {}   -- [controller] = {player, frame, dirs}
mod.knifeVolley   = {}   -- [controller] = {count, dir, player, frame}
mod.knifeDots     = {}
mod.momKnifeMode  = {}
mod.spiritSwordMode = {}
mod.momKnifeCount = {}
mod.clawNextFire  = {}
mod.c531Shots     = {}
mod.jacobWaves    = {}
mod.bombBursts    = {}
mod.mawCharge     = {}
mod.startEnergy   = 0
mod.energyApplied = {}
mod.lastSavedEnergy = nil
mod.lastKnownEnergy = 0
mod.voltDamage    = {}   -- [controller] = accumulated 4.5 Volt damage
mod.voltThreshold = {}
mod.clearRoom     = nil
mod.clearWas      = false
mod.clearGranted  = {}
mod.roomChargeStart = {}
mod.preClearCharge = {}
mod.lastChargeGainFrame = {}
mod.greedWave     = nil
mod.boltInitialized = {}
mod.boltFirstUsed = {}
mod.boltRoomIdx = {}
mod.boltLadderActive = {}
mod.continuedRun = false
mod.cacheFrame = -1
mod.cacheEntities = nil
mod.cacheGrids = nil
mod.initDone      = {}
mod.playerPtr     = {}
mod.pendingSetup  = {}   -- [controller] = wait a few frames before granting items
mod.sizeApplied   = {}
mod.sizeValue     = {}
mod.sizeMod       = {}
mod.sizeBaseline  = {}
mod.sizeInit      = {}
mod.lastSize      = {}
mod.lastSpriteScale = {}
mod.rebaseUntil   = {}
mod.statBase      = {}   -- [controller] = {damage=, range=, ...} before our cache edit
mod.statApplied   = {}   -- [controller] = {damage=, range=, ...} after our cache edit
mod.lastShotSpeed = {}
mod.lastTotal     = {}   -- [controller] = charges + energy (for bulb refresh)
mod.batteryCount  = {}
mod.batteryIds    = nil
mod.batteryTrinketIds = nil
mod.packCount     = {}
mod.killCount     = {}
mod.costumeFixed  = {}
mod.glowFixed     = {}
mod.invincibleShield = {}  -- [cid] = true while the mod granted the shield
mod.shieldNextFx = {}      -- [cid] = next frame a shield ring may be emitted
mod.shieldSprites = {}     -- [cid] = Sprite used to draw the shield bubble
mod.__shieldSourceSeen = {} -- [cid] = last invincibility-source state (diagnostics)
mod.itHurtsWindow = {}     -- [cid] = last frame It Hurts tears are allowed
mod.neptuneCharge = {}     -- [cid] = Neptunus charge, 0..NEPTUNE_MAX
mod.invincibleCache = {}   -- [cid] = { frame, value } per-tick invincibility memo
mod.costumeSprites = {}
mod.bodySprites   = {}
mod.drawSprites   = {}
mod.currentAnim   = {}
mod.deathStart    = {}
mod.hangedBuffUntil = {}
mod.clawKillMarks = {}
mod.lingeringClaws = {}
mod.choc          = {}
mod.chocLastDir   = {}
mod.curseEye      = {}
mod.curseEyeQueue = {}
mod.curseEyeLastDir = {}
mod.hourglassReset = {}
mod.pendingBulbRefresh = {}
mod.pendingOneShotCharge = {}
mod.ambushWave = {}      -- [cid] = last challenge/boss-rush wave number seen
mod.ambushSeen = {}      -- [cid] = an enemy already spawned in this wave
mod.sadBombFrame = {}    -- [cid] = frame the Sad Bombs claw ring was spawned
mod.DEBUG_LOG = false
mod.endingGuard = false
mod.pendingNightmareEnding = false
mod.tearsDisabled = {}
mod.techLaserDisabled = {}
mod.lungDisabled  = {}
mod.clawSoundId = nil
mod.cameraShootHeld = {}
mod.trisagionMode = {}
mod.bodyFrame     = {}
mod.clawDrawnFrame = {}  -- [cid] = frame the swings were drawn by the player render
mod.clawInWater   = {}   -- [cid] = last drawn pass was the flooded-room pass
mod.renderDrawn   = {}
mod.transitionBodyFrame = {}
mod.bodyDrawnFrame = {}
mod.lastPostRenderFrame = -100
mod.attackUntil   = {}
mod.attackStart   = {}
mod.attackLife    = {}
mod.attackDir     = {}
mod.attackAnim    = {}
mod.clawToggle    = {}
mod.lastHp        = {}
mod.hurtStart     = {}
mod.hurtUntil     = {}
mod.fusionEnsured = {}
mod.cosmeticTick  = {}
mod.rings         = {}   -- [controller] = {pos, radius, untilFrame}
mod.runSerial     = 0

-- ============================================================ helpers
local function safe(fn, ...)
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
    return nil
end

function mod:Log(...)
    if not self.DEBUG_LOG then return end
    local parts = {}
    for i = 1, select("#", ...) do
        parts[#parts + 1] = tostring((select(i, ...)))
    end
    safe(Isaac.DebugString, "[Zekrom] " .. table.concat(parts, " "))
end

function mod:ResolveTypes()
    local pt = safe(Isaac.GetPlayerTypeByName, ZEKROM_NAME, false)
    if pt and pt ~= 0 then playerType = pt end
    local bid = safe(Isaac.GetItemIdByName, BOLT_NAME)
    if bid and bid ~= 0 then boltId = bid end
    local sv = safe(Isaac.GetEntityVariantByName, SWING_NAME)
    if sv and sv ~= 0 then swingVariant = sv end
    return playerType, boltId, swingVariant
end

function mod:IsZekrom(player)
    if not player or not player:Exists() then return false end
    if not playerType then self:ResolveTypes() end
    if not playerType then return false end
    return player:GetPlayerType() == playerType
end

local function cid(player)
    if not player then return 0 end
    local game = Game()
    if game then
        local target = GetPtrHash(player)
        for i = 0, game:GetNumPlayers() - 1 do
            local p = Isaac.GetPlayer(i)
            if p and GetPtrHash(p) == target then return i end
        end
    end
    return player.ControllerIndex or 0
end

local function getCharge(player, slot)
    local n = safe(function() return player:GetActiveCharge(slot) end)
    if n == nil then n = safe(function() return player:GetActiveCharge() end) end
    return n or 0
end

local function getMaxCharge(player, slot)
    local n = safe(function() return player:GetActiveMaxCharge(slot) end)
    if n == nil then n = safe(function() return player:GetActiveMaxCharge() end) end
    return n or 0
end

local function getBatteryCharge(player, slot)
    if not safe(function() return player:HasCollectible(63) end) then return 0 end
    local desc = safe(function() return player:GetActiveItemDesc(slot) end)
    local n = desc and safe(function() return desc.BatteryCharge end)
    return n or 0
end

local function getDescMaxCharge(player, slot)
    local desc = safe(function() return player:GetActiveItemDesc(slot) end)
    local n = desc and safe(function() return desc.MaxCharge end)
    return n
end

local function getActiveItem(player, slot)
    return safe(function() return player:GetActiveItem(slot) end)
end

function mod:GetBoltSlot(player)
    if not boltId then self:ResolveTypes() end
    if not boltId then return nil end
    local pocketSlot = ActiveSlot and ActiveSlot.SLOT_POCKET or 2
    if getActiveItem(player, pocketSlot) == boltId then return pocketSlot end
    if getActiveItem(player, 0) == boltId then return 0 end
    return nil
end

function mod:GetMainActive(player)
    return getActiveItem(player, 0) or 0
end

function mod:IsMainActiveFull(player)
    local item = self:GetMainActive(player)
    if item == 0 then return true end
    local base = self:GetBaseMaxCharge(player, 0)
    if base <= 0 then return true end
    if getCharge(player, 0) < base then return false end
    if safe(function() return player:HasCollectible(ID_BATTERY) end) then
        return getBatteryCharge(player, 0) >= base
    end
    return true
end

-- Energy should only accumulate when the main active cannot take the charge
-- any more: with an empty slot there is nothing to fill, and a full slot is
-- the only state in which GetEnergyCap opens. Awarding energy while the bar
-- still has room would silently delete the payout.
function mod:CanAccumulateEnergy(player)
    return self:IsMainActiveFull(player)
end

function mod:TechXBlocksShotSpeed(player)
    if not player or safe(function() return player:HasCollectible(395) end) ~= true then
        return false
    end
    -- Tech X is "covered" by these attack modes; in those cases the energy
    -- shot-speed bonus is allowed again.
    for _, id in ipairs({ 52, 168, 579, 678 }) do
        if safe(function() return player:HasCollectible(id) end) == true then
            return false
        end
    end
    return true
end

function mod:HasC531Override(player)
    if self:HasClawOverride(player) then return true end
    return safe(function() return player:HasCollectible(114) end) == true
        or safe(function() return player:HasCollectible(579) end) == true
end

function mod:HasC531FireRateRemoval(player)
    if safe(function() return player:HasCollectible(531) end) ~= true then return false end
    if self:HasC531Override(player) then return false end
    return safe(function() return player:HasCollectible(149) end) == true
        or safe(function() return player:HasCollectible(229) end) == true
end

local overrideItems = { 678, 52, 168, 118, 329 }
-- Mom's Knife + Tech X is a vanilla synergy: the thrown knife carries the
-- Tech X laser ring (scaled by charge). When both are held the mod steps out
-- of the way and lets the game run the throw and the ring natively.
local ID_TECH_X = 395
function mod:HasKnifeTechX(player)
    if not player then return false end
    return safe(function() return player:HasCollectible(114) end) == true
        and safe(function() return player:HasCollectible(ID_TECH_X) end) == true
end
function mod:HasClawOverride(player, hasSword)
    if not player then return false end
    -- Spirit Sword overrides Dr. Fetus: holding both suppresses the Fetus
    -- attack, and the claw is what replaces it. Letting the Fetus flag win
    -- would leave the player with neither the Fetus tear nor the claw.
    if hasSword == nil then
        hasSword = safe(function() return player:HasCollectible(ID_SPIRIT_SWORD) end) == true
    end
    if not hasSword and self:HasKnifeTechX(player) then return true end
    for _, id in ipairs(overrideItems) do
        if id == 52 and hasSword then
            -- covered by Spirit Sword, skip
        elseif safe(function() return player:HasCollectible(id) end) then
            return true
        end
    end
    return false
end

-- Soy Milk / Almond Milk cancel the charged attack modes. Callers of
-- UpdateChocolateMilk / UpdateCurseEye return false for these players so the
-- per-frame dispatch falls through to the fire-rate driven UpdateNormalClaw.
function mod:HasMilkFire(player)
    if not player then return false end
    return safe(function() return player:HasCollectible(ID_SOY_MILK) end) == true
        or safe(function() return player:HasCollectible(ID_ALMOND_MILK) end) == true
end

-- Monstro's Lung (c229) is covered by the claw: its charged burst is replaced
-- by the claw attack, so its x4.3 tear-delay penalty (fire rate x10/43) has to
-- be undone. Modes that replace the claw with a native weapon, and Spirit
-- Sword, keep vanilla Lung behaviour instead.
function mod:IsLungCoveredByClaw(player)
    if not player then return false end
    if safe(function() return player:HasCollectible(ID_MONSTROS_LUNG) end) ~= true then
        return false
    end
    if self:HasClawOverride(player) then return false end
    if safe(function() return player:HasCollectible(ID_SPIRIT_SWORD) end) == true then
        return false
    end
    return true
end

function mod:IsTimedActive(player, slot)
    local item = getActiveItem(player, slot)
    if not item or item == 0 then return false end
    local cfg = safe(function() return Isaac.GetItemConfig():GetCollectible(item) end)
    if not cfg then return false end
    if ItemConfigChargeType and ItemConfigChargeType.TIMED
        and safe(function() return cfg.ChargeType == ItemConfigChargeType.TIMED end) then
        return true
    end
    -- Some custom/vanilla 10s actives have a large frame count but do not
    -- expose ChargeType; normal charge counts never reach 30.
    local maxCharges = safe(function() return cfg.MaxCharges end) or 0
    return maxCharges >= 30
end

-- One "charge point" is one full bar. Timed actives store their bar length
-- (e.g. 600 frames) in the charge field, so one point must add a whole bar.
function mod:GetChargeUnit(player, slot)
    if self:IsTimedActive(player, slot) then
        return math.max(1, self:GetBaseMaxCharge(player, slot))
    end
    return 1
end

-- b: charge contributed by The Battery in the main active slot. For
-- time-charged items this extra bar is binary (0 when not full, 1 when full).
function mod:GetBatteryCharge(player)
    local item = self:GetMainActive(player)
    if item == 0 then return 0 end
    if not safe(function() return player:HasCollectible(ID_BATTERY) end) then return 0 end
    local base = self:GetBaseMaxCharge(player, 0)
    if base <= 0 then return 0 end
    local b = getBatteryCharge(player, 0)
    if self:IsTimedActive(player, 0) then
        -- Time-charged items store a large raw battery value; for the bulb
        -- passive it is a binary extra bar: 0 while charging, 1 when full.
        return (b >= base) and 1 or 0
    end
    if b > base + 2 then
        self:Log("battery raw=" .. tostring(b) .. " base=" .. tostring(base)
            .. " item=" .. tostring(item) .. " not timed")
    end
    return math.max(0, math.min(base, b))
end

function mod:GetBulbCharge(player)
    return self:GetBatteryCharge(player)
end

-- One source of truth for both the gameplay cap and the two HUD banks.
function mod:GetEnergyLayout(player)
    local cells = 6 + 4 * math.max(0, self:CountBatteryItems(player) or 0)
    return cells, self:HasBirthright(player) and 2 or 1
end

function mod:GetEnergyCap(player)
    local cells, rows = self:GetEnergyLayout(player)
    return cells * rows
end

function mod:GetSize(player)
    -- SpriteScale.X is negative while the character faces left; comparing the
    -- signed value treats every turn as a size change. Always use magnitude.
    local s = math.abs(safe(function() return player.SpriteScale.X end) or 1.0)
    if s <= 0 then s = 1.0 end
    return s
end

-- x = number of net size-ups. Initial +1 (the character is 1.15x), then each
-- visible size change from items counts +1 / -1, clamped as in the old mod.
function mod:GetSizeMod(player)
    local x = self.sizeMod[cid(player)] or 1
    return math.max(-5, math.min(20, x))
end

function mod:ApplyInitialSize(player)
    local key = cid(player)
    if self.sizeInit[key] then return end
    self.sizeInit[key] = true

    local cur = math.abs(safe(function() return player.SpriteScale.X end) or 1.0)
    if cur <= 0 then cur = 1.0 end
    local target = math.max(cur, 1.15)
    safe(function() player.SpriteScale = Vector(target, target) end)

    self.sizeMod[key] = 1
    self.sizeValue[key] = target
    self.lastSpriteScale[key] = target
    self.lastSize[key] = safe(function() return player.SizeMulti.X end) or 1.0
    self.rebaseUntil[key] = ((Game() and Game():GetFrameCount()) or 0) + 5
    safe(function() player:AddCacheFlags(CacheFlag.CACHE_ALL) end)
    safe(function() player:EvaluateItems() end)
end

function mod:TrackSize(player)
    local key = cid(player)
    if not self.sizeInit[key] then return end
    local now = (Game() and Game():GetFrameCount()) or 0
    local sm = math.abs(safe(function() return player.SizeMulti.X end) or 1.0)
    -- Signed SpriteScale.X flips with the facing direction; using it raw made
    -- every left/right turn look like a size change and walked sizeMod down to
    -- its clamp, which silently crushed the damage multiplier.
    local ss = math.abs(safe(function() return player.SpriteScale.X end) or 1.0)
    if ss <= 0 then ss = 1.0 end
    local lsm = self.lastSize[key] or sm
    local lss = self.lastSpriteScale[key] or ss

    -- Self-heal for saves already damaged by the signed-scale bug: the counter
    -- can be pinned near its lower clamp while the sprite never actually
    -- shrank. Reset it once so an in-progress run recovers without a restart.
    local baseline = self.sizeBaseline[key]
    if not baseline then
        self.sizeBaseline[key] = ss
    elseif (self.sizeMod[key] or 1) <= -4 and math.abs(ss - baseline) < 0.01 then
        self.sizeMod[key] = 1
        self.lastSize[key] = sm
        self.lastSpriteScale[key] = ss
        self:Log("sizeMod self-heal: pinned counter reset to 1")
        safe(function() player:AddCacheFlags(CacheFlag.CACHE_DAMAGE) end)
        safe(function() player:EvaluateItems() end)
        return
    end

    if now <= (self.rebaseUntil[key] or 0) then
        self.lastSize[key] = sm
        self.lastSpriteScale[key] = ss
        self.sizeValue[key] = ss
        return
    end

    local dSM = sm - lsm
    local dSS = ss - lss
    local adSM, adSS = math.abs(dSM), math.abs(dSS)
    if adSM < 0.005 and adSS < 0.005 then return end

    -- Pick the axis that moved, and whether it moved up or down.
    local useSM = adSM >= adSS
    local delta = useSM and dSM or dSS
    local prev = useSM and lsm or lss
    -- SizeMulti is multiplicative: Big Mushroom c625 takes it 1 -> 2, i.e. a
    -- doubling, not "one step". The old code gave any change exactly +-1, so the
    -- baseline moved the full distance while the counter advanced by one, and
    -- the damage multiplier (6 + x) / 6 never caught up -- a damage item left
    -- ATK lower than before. Derive the step from the ratio instead of the raw
    -- difference so a doubling is worth log2(2) / 0.25 = 4 steps regardless of
    -- what the absolute size was.
    local step
    if prev > 0.001 and math.abs(delta) >= 0.25 then
        -- Ratio of the larger to the smaller so shrinking scales symmetrically.
        local after = math.abs(prev + delta)
        local ratio = math.max(prev, after) / math.max(0.001, math.min(prev, after))
        step = math.floor(math.log(ratio) / math.log(1.185) + 0.5)
    else
        step = 1
    end
    step = math.max(1, math.min(step, 6))
    local x = (self.sizeMod[key] or 1) + (delta > 0 and step or -step)
    self.sizeMod[key] = math.max(-5, math.min(20, x))
    self.sizeValue[key] = ss
    self.lastSize[key] = sm
    self.lastSpriteScale[key] = ss
    safe(function() player:AddCacheFlags(CacheFlag.CACHE_DAMAGE) end)
    safe(function() player:EvaluateItems() end)
end

function mod:HasBirthright(player)
    return safe(function() return player:HasCollectible(ID_BIRTHRIGHT) end) == true
end

-- ============================================================ energy
function mod:GetEnergy(playerOrCid)
    local key = type(playerOrCid) == "number" and playerOrCid or cid(playerOrCid)
    return self.energy[key] or 0
end

function mod:AddEnergy(player, amount)
    if not player or not amount or amount <= 0 then return end
    if self:HasBirthright(player) then amount = amount * 2 end
    self:AddEnergyRaw(player, amount)
end

-- Internal: add exactly this much (callers handle Birthright doubling).
function mod:AddEnergyRaw(player, amount)
    if not player or not amount or amount <= 0 then return end
    local key = cid(player)
    local cap = self:GetEnergyCap(player)
    local current = self.energy[key] or 0
    local v = math.min(cap, current + amount)
    if v ~= current then
        self.energy[key] = v
        self:QueueBulbRefresh(player)
    end
end

-- Base max charge comes from ItemConfig, not the engine's effective max
-- (GetActiveMaxCharge already includes The Battery on this build).
function mod:GetBaseMaxCharge(player, slot)
    local item = getActiveItem(player, slot)
    if not item or item == 0 then return 0 end
    local descMax = getDescMaxCharge(player, slot)
    if descMax and descMax > 0 then return descMax end
    if DYNAMIC_MAX_ACTIVES[item] then
        local engine = getMaxCharge(player, slot)
        if engine and engine > 0 then return engine end
    end
    local cfg = safe(function() return Isaac.GetItemConfig() end)
    local ic = cfg and safe(function() return cfg:GetCollectible(item) end)
    local max = ic and safe(function() return ic.MaxCharges end)
    if not max or max <= 0 then max = getMaxCharge(player, slot) end
    return max or 0
end

function mod:GetActiveTotal(player, slot)
    return getCharge(player, slot) + getBatteryCharge(player, slot)
end

function mod:GetActiveTotalMax(player, slot)
    local base = self:GetBaseMaxCharge(player, slot)
    if base <= 0 then return 0 end
    local item = getActiveItem(player, slot)
    local oneShot = slot == 0 and item and ONE_SHOT_ACTIVES[item] == true
    if not oneShot and safe(function() return player:HasCollectible(ID_BATTERY) end) then
        return base * 2
    end
    return base
end

-- The Battery's extra bar is the same width as the normal bar.
function mod:GetTotalActiveMax(player, slot)
    local base = self:GetBaseMaxCharge(player, slot)
    if base <= 0 then return 0 end
    if safe(function() return player:HasCollectible(ID_BATTERY) end) then
        base = base * 2
    end
    if self:HasBirthright(player) then
        base = base * 2
    end
    return base
end

function mod:CanActiveAcceptCharge(player)
    local item = self:GetMainActive(player)
    if item == 0 then return false end
    local maxTotal = self:GetActiveTotalMax(player, 0)
    if maxTotal <= 0 then return false end
    return self:GetActiveTotal(player, 0) < maxTotal
end

function mod:IsOneShotActive(player)
    local item = self:GetMainActive(player)
    return item and ONE_SHOT_ACTIVES[item] == true
end

function mod:RechargeOneShotFromEnergy(player)
    if not self:IsOneShotActive(player) then return end
    local slot = ActiveSlot and ActiveSlot.SLOT_PRIMARY or 0
    local base = self:GetBaseMaxCharge(player, slot)
    if base <= 0 then return end
    local normal = getCharge(player, slot)
    if normal >= base then return end
    local key = cid(player)
    local energy = self:GetEnergy(player)
    if energy <= 0 then return end
    local add = math.min(energy, base - normal)
    safe(function() player:SetActiveCharge(normal + add, slot) end)
    local after = getCharge(player, slot)
    local used = math.max(0, after - normal)
    if used > 0 then
        self.energy[key] = energy - used
        self:QueueBulbRefresh(player)
    end
end

-- Room-clear / 4.5 Volt charge gain. Fills the main active's normal then
-- battery bar; any overflow becomes energy. Never touches the pocket slot.
function mod:AddChargeGain(player, amount, source, alreadyApplied)
    if not player or not amount or amount <= 0 then return end
    local gainKey = cid(player)
    local gainFrame = (Game() and Game():GetFrameCount()) or 0
    if source == "volt" and self.lastChargeGainFrame[gainKey] == gainFrame then
        self:Log("charge gain skipped duplicate frame source=" .. tostring(source))
        return
    end
    if source == "volt" then self.lastChargeGainFrame[gainKey] = gainFrame end

    if self:HasBirthright(player) then amount = amount * 2 end
    local unit = self:GetChargeUnit(player, 0)
    if alreadyApplied and alreadyApplied > 0 then
        amount = amount - math.ceil(alreadyApplied / unit)
        self:QueueBulbRefresh(player)
        if amount <= 0 then return end
    end
    local requested = amount
    local item = self:GetMainActive(player)
    local maxTotal = self:GetActiveTotalMax(player, 0)
    if item == 0 or maxTotal <= 0 then
        self:AddEnergyRaw(player, requested)
        return
    end
    local beforeTotal = self:GetActiveTotal(player, 0)
    local target = math.min(maxTotal, beforeTotal + requested * unit)
    if target > beforeTotal then
        safe(function() player:SetActiveCharge(target, 0) end)
    end
    local rawApplied = math.max(0, self:GetActiveTotal(player, 0) - beforeTotal)
    local applied = math.min(requested, math.ceil(rawApplied / unit))
    if source == "volt" then applied = math.min(requested, math.floor(rawApplied / unit + 0.5)) end
    local overflow = requested - applied
    if overflow > 0 then
        self:AddEnergyRaw(player, overflow)
    end
    self:Log("charge gain source=" .. tostring(source) .. " requested=" .. tostring(requested)
        .. " applied=" .. tostring(applied) .. " total=" .. tostring(beforeTotal)
        .. "->" .. tostring(self:GetActiveTotal(player, 0)) .. " max=" .. tostring(maxTotal))
    self:QueueBulbRefresh(player)
end

function mod:GrantRoomClearCharge(player, amount, finalRequested)
    if not player then return end
    local requested = finalRequested or amount
    if not finalRequested and self:HasBirthright(player) then requested = requested * 2 end
    if requested <= 0 then return end
    local mainItem = self:GetMainActive(player)
    if mainItem == boltId then
        -- Fusion Bolt must not gain charge from room clears.
        return
    end
    local maxTotal = self:GetActiveTotalMax(player, 0)
    if mainItem == 0 or maxTotal <= 0 then
        self:AddEnergyRaw(player, requested)
        return
    end
    local unit = self:GetChargeUnit(player, 0)
    local beforeTotal = self:GetActiveTotal(player, 0)
    local target = math.min(maxTotal, beforeTotal + requested * unit)
    if target > beforeTotal then
        safe(function() player:SetActiveCharge(target, 0) end)
    end
    local rawApplied = math.max(0, self:GetActiveTotal(player, 0) - beforeTotal)
    local applied = math.min(requested, math.floor(rawApplied / unit + 0.5))
    local overflow = requested - applied
    if overflow > 0 then
        self:AddEnergyRaw(player, overflow)
    end
    self:Log("room clear grant requested=" .. tostring(requested)
        .. " applied=" .. tostring(applied) .. " total=" .. tostring(beforeTotal)
        .. "->" .. tostring(self:GetActiveTotal(player, 0)) .. " max=" .. tostring(maxTotal))
    self:QueueBulbRefresh(player)
end

function mod:AddChargeToSlot(player, slot, amount)
    if not player or not amount or amount <= 0 then return end
    local maxTotal = self:GetActiveTotalMax(player, slot)
    if maxTotal <= 0 then
        self:AddEnergyRaw(player, amount)
        return
    end
    local unit = self:GetChargeUnit(player, slot)
    local beforeTotal = self:GetActiveTotal(player, slot)
    local target = math.min(maxTotal, beforeTotal + amount * unit)
    if target > beforeTotal then
        safe(function() player:SetActiveCharge(target, slot) end)
    end
    local rawApplied = math.max(0, self:GetActiveTotal(player, slot) - beforeTotal)
    local applied = math.min(amount, math.floor(rawApplied / unit + 0.5))
    if applied < amount then
        self:AddEnergyRaw(player, amount - applied)
    end
    self:QueueBulbRefresh(player)
end

function mod:QueueBulbRefresh(player)
    if not player then return end
    self.pendingBulbRefresh[cid(player)] = true
end

function mod:RefreshBulbStats(player)
    if self:EndingGuardActive() then return end
    if not self:IsZekrom(player) then return end
    local game = Game()
    if not game then return end
    local room = safe(function() return game:GetRoom() end)
    local level = safe(function() return game:GetLevel() end)
    if not room or not level then return end
    local rt = safe(function() return room:GetType() end)
    local st = safe(function() return level:GetStage() end)
    if rt == 0 or (st and st <= 0) then return end
    local flags = CacheFlag.CACHE_DAMAGE | CacheFlag.CACHE_FIREDELAY | CacheFlag.CACHE_RANGE
        | CacheFlag.CACHE_SPEED | CacheFlag.CACHE_SHOTSPEED | CacheFlag.CACHE_LUCK
        | CacheFlag.CACHE_FLYING
    safe(function() player:AddCacheFlags(flags) end)
    safe(function() player:EvaluateItems() end)
end

-- Count collectibles that carry ItemConfig.TAG_BATTERY (REPENTOGON API).
function mod:GetBatteryIds()
    if self.batteryIds then return self.batteryIds end
    local ids = {}
    local cfg = safe(function() return Isaac.GetItemConfig() end)
    local tag = (ItemConfig and ItemConfig.TAG_BATTERY) or 16
    if cfg then
        local maxId = safe(function() return cfg:GetCollectibles().Size - 1 end) or 800
        for id = 1, maxId do
            local item = safe(function() return cfg:GetCollectible(id) end)
            if item then
                local has = safe(function() return item:HasTags(tag) end)
                if has then ids[#ids + 1] = id end
            end
        end
    end
    if #ids == 0 then ids = { 63 } end
    self.batteryIds = ids
    self:Log("battery tag ids=" .. table.concat(ids, ","))
    return ids
end

-- Count only known battery-tagged collectibles. Calling GetCollectibleNum for
-- every id (including knife pieces) from a room-clear path crashed natively.
function mod:GetBatteryTrinketIds()
    if self.batteryTrinketIds then return self.batteryTrinketIds end
    local ids = {}
    local cfg = safe(function() return Isaac.GetItemConfig() end)
    local tag = (ItemConfig and ItemConfig.TAG_BATTERY) or 16
    if cfg then
        local maxId = safe(function() return cfg:GetTrinkets().Size - 1 end) or 200
        for id = 1, maxId do
            local trinket = safe(function() return cfg:GetTrinket(id) end)
            if trinket and safe(function() return trinket:HasTags(tag) end) then
                ids[#ids + 1] = id
            end
        end
    end
    self.batteryTrinketIds = ids
    self:Log("battery trinket ids=" .. table.concat(ids, ","))
    return ids
end

function mod:CountBatteryItems(player)
    local key = cid(player)
    local frame = (Game() and Game():GetFrameCount()) or 0
    local bucket = math.floor(frame / 15)
    local cached = self.batteryCount[key]
    if cached and cached.bucket == bucket then return cached.count end
    local count = 0
    local cfg = safe(function() return Isaac.GetItemConfig() end)
    if cfg then
        for _, id in ipairs(self:GetBatteryIds()) do
            local n = safe(function() return player:GetCollectibleNum(id) end) or 0
            if n > 0 then count = count + n end
        end
    end
    for _, id in ipairs(self:GetBatteryTrinketIds()) do
        local n = safe(function() return player:GetTrinketMultiplier(id) end) or 0
        if n <= 0 and safe(function() return player:HasTrinket(id) end) then n = 1 end
        if n > 0 then count = count + n end
    end
    self.batteryCount[key] = { bucket = bucket, count = count }
    return count
end

-- Bulb stacks = stored energy e + battery charge b in the main active.
function mod:GetBulbStacks(player)
    local n = self:GetEnergy(player) + self:GetBatteryCharge(player)
    if n < 0 then n = 0 end
    return n
end

-- Cache helpers: if the engine re-runs a cache callback without resetting the
-- stat, `cur == applied`, so reuse the original base instead of compounding.
local function cacheBase(cur, applied, base)
    if base == nil or applied == nil then return cur end
    if math.abs(cur - applied) > 0.0001 then return cur end
    return base
end

-- ============================================================ cache
function mod:OnEvaluateCache(player, flag)
    if not player or not self:IsZekrom(player) then return end
    local cidv = cid(player)

    local sizeMult = self:GetSize(player)
    local stacks = self:GetBulbStacks(player)
    local baseSet = self.statBase[cidv]
    local appliedSet = self.statApplied[cidv]
    if not baseSet then baseSet = {}; self.statBase[cidv] = baseSet end
    if not appliedSet then appliedSet = {}; self.statApplied[cidv] = appliedSet end

    if flag == CacheFlag.CACHE_SIZE then
        -- Size is set once by ApplyInitialSize; never multiply it every cache.
        self.sizeValue[cidv] = self:GetSize(player)
        return

    elseif flag == CacheFlag.CACHE_DAMAGE then
        local x = self:GetSizeMod(player)
        local ss = safe(function() return player.ShotSpeed end) or 1.0
        if ss <= 0 then ss = 1.0 end
        local mult
        -- Converting shot speed into attack is a claw rule. Once a native
        -- attack item takes the claw over (Brimstone, Dr. Fetus, Spirit Sword,
        -- Mom's Knife + Tech X, ...) its damage must not keep growing with
        -- shot speed: the shot-speed factor is dropped for those players.
        if self:HasClawOverride(player) then
            mult = (6 + x) / 6
        else
            mult = math.sqrt(ss) * (6 + x) / 6
        end

        local cur = player.Damage or 3.5
        local storedBase = baseSet.damage
        local base = cacheBase(cur, appliedSet.damage, storedBase)
        -- Ipecac's +40 flat damage is only worth +2 ATK for Zekrom. The guard
        -- is "does this value still contain the +40", not a previous-value
        -- comparison: a corrected base sits far below 35, so the subtraction is
        -- idempotent and cannot run twice on the same number. Comparing against
        -- the last written value was what subtracted it a second time after an
        -- outside buff (Keeper's Sack) touched player.Damage.
        local hasIpecac = safe(function()
            return player:HasCollectible(ID_IPECAC) end) == true
        if hasIpecac then
            local override = false
            for id in pairs(IPECAC_STAT_OVERRIDES) do
                if safe(function() return player:HasCollectible(id) end) then
                    override = true
                    break
                end
            end
            if override then
                -- Tear replacements suppress Ipecac's raw stats entirely, so
                -- only the +2 is added, once per fresh base.
                if base ~= storedBase then base = base + 2.0 end
            elseif base >= 35 then
                -- The engine reports Ipecac's raw +40 on top of everything else,
                -- so undo it and credit the +2 the mod actually allows. The
                -- >= 35 test is what makes this idempotent, but it also used to
                -- be a cliff: a base landing in [35, 40) satisfied the test
                -- without actually containing the full +40, and
                -- base - 40 + 2 then collapsed toward zero. Only subtract when
                -- the reported value really is +40 over a sane base.
                if base >= 40 then
                    base = base - 40.0 + 2.0
                end
            end
        end
        baseSet.damage = base

        -- Character's innate 0.8x attack modifier. It multiplies with item
        -- damage multipliers instead of being added to them. Birthright does
        -- not change this formula; it only doubles energy cap/gains.
        -- Single-eye items (155 The Peeper, 731 Stye) share one multiplier
        -- zone: they add together and multiply the rest of the damage chain.
        -- Applied to player.Damage so the stat panel reflects it too; the claw
        -- reads player.Damage, so it inherits the same multiplier once.
        local eyeMult = 1.0
        if safe(function() return player:HasCollectible(155) end) then eyeMult = eyeMult + 0.17 end
        if safe(function() return player:HasCollectible(731) end) then eyeMult = eyeMult + 0.14 end
        local target = (base + 0.2 * stacks) * mult * 0.8 * eyeMult
        if safe(function() return player:HasCollectible(ID_SPIRIT_SWORD) end) then
            target = target + 3.5
        end
        -- Zekrom's claw damage never legitimately lands below 1; a sub-1 panel
        -- value means one of the corrections above went wrong, so leave a
        -- breadcrumb with the exact inputs instead of guessing later.
        if target < 1.0 then
            safe(function()
                Isaac.DebugString("[Zekrom][DMG] target=" .. tostring(target)
                    .. " cur=" .. tostring(cur)
                    .. " storedBase=" .. tostring(storedBase)
                    .. " applied=" .. tostring(appliedSet.damage)
                    .. " base=" .. tostring(base)
                    .. " sizeMod=" .. tostring(x)
                    .. " mult=" .. tostring(mult)
                    .. " ss=" .. tostring(ss)
                    .. " stacks=" .. tostring(stacks)
                    .. " ipecac=" .. tostring(safe(function()
                        return player:HasCollectible(ID_IPECAC) end)))
            end)
        end
        player.Damage = target
        appliedSet.damage = target

    elseif flag == CacheFlag.CACHE_FIREDELAY then
        local cur = player.MaxFireDelay or 10
        local storedBase = baseSet.firedelay
        -- NOTE: MaxFireDelay is not linear in the panel value we write back
        -- (target = 30/baseTears - 1), so a "previous applied + difference"
        -- scheme is meaningless here: it subtracted a panel value from a delay
        -- and drove the base negative, which showed up as an absurd fire rate.
        -- Keep the original guard instead: only a value the engine recomputed
        -- (cur != applied) is treated as a fresh base.
        local base = cacheBase(cur, appliedSet.firedelay, storedBase)
        local hasIpecacFire = safe(function()
            return player:HasCollectible(ID_IPECAC) end) == true
        if hasIpecacFire and base ~= storedBase then
            local override = false
            for id in pairs(IPECAC_STAT_OVERRIDES) do
                if safe(function() return player:HasCollectible(id) end) then
                    override = true
                    break
                end
            end
            -- Tear replacements suppress Ipecac's x0.33 penalty entirely.
            if not override then base = base * 0.33 end
        end
        -- Monstro's Lung multiplies tear delay by 4.3 (fire rate x10/43). The
        -- claw replaces its burst, so undo that penalty.
        if self:IsLungCoveredByClaw(player) and base ~= storedBase then
            base = base * (10.0 / 43.0)
        end
        baseSet.firedelay = base
        -- Energy adds a flat fire-rate PANEL correction (+0.14 per point),
        -- instead of subtracting from MaxFireDelay and letting the game's
        -- nonlinear/capped formula amplify it.
        local baseTears = 30.0 / (base + 1.0)
        if not self:HasClawOverride(player) then
            baseTears = baseTears * 0.5
        end
        -- Direct panel correction: +0.14 fire-rate points per energy.
        -- Do not clamp the panel at 5; otherwise high energy stops helping.
        local targetTears = math.max(0.02, baseTears + 0.05 * stacks)
        -- The panel caps at 5; anything above that means the delay base went
        -- wrong somewhere above. Leave the inputs behind instead of guessing.
        if targetTears > 5.0 then
            safe(function()
                Isaac.DebugString("[Zekrom][FIRE] targetTears=" .. tostring(targetTears)
                    .. " cur=" .. tostring(cur)
                    .. " storedBase=" .. tostring(storedBase)
                    .. " applied=" .. tostring(appliedSet.firedelay)
                    .. " base=" .. tostring(base)
                    .. " baseTears=" .. tostring(baseTears)
                    .. " stacks=" .. tostring(stacks)
                    .. " clawOverride=" .. tostring(self:HasClawOverride(player))
                    .. " ipecac=" .. tostring(safe(function()
                        return player:HasCollectible(ID_IPECAC) end)))
            end)
        end
        local target = 30.0 / targetTears - 1.0
        if self:HasC531FireRateRemoval(player) then
            -- The game sees claw as WEAPON_TEARS. Haemolacria: a=2 when
            -- there is no Ipecac, a=1 with Ipecac; b=10, c=0 (Lung c/2=0).
            local hasIpecac = safe(function() return player:HasCollectible(149) end) == true
            local a = hasIpecac and 1 or 2
            local T = 30.0 / (base + 1.0)
            local m = 30.0 / (30.0 * a + 10.0 * T)
            target = target * m
        end
        if target < 0.1 then target = 0.1 end
        player.MaxFireDelay = target
        appliedSet.firedelay = target

    elseif flag == CacheFlag.CACHE_RANGE then
        -- Start at 3.5 panel range. Range items above the engine baseline are
        -- still only worth 50%.
        local cur = player.TearRange or BASE_TEAR_RANGE
        local base = cacheBase(cur, appliedSet.range, baseSet.range)
        baseSet.range = base
        if self:HasClawOverride(player) then
            -- Native attack modes do not use the claw range penalties.
            player.TearRange = base
            appliedSet.range = base
            return
        end
        -- First evaluation establishes the character's 3.5 starting panel.
        -- After that use the real TearRange so 3.5→6.5 and all range upgrades
        -- are visible instead of being clamped to the starting value.
        local tr
        if appliedSet.range == nil then
            tr = INITIAL_TEAR_RANGE
        else
            tr = base
        end
        if tr <= 0 then tr = 1 end
        player.TearRange = tr
        appliedSet.range = tr

    elseif flag == CacheFlag.CACHE_SPEED then
        -- No movement-speed bonus from energy/bulbs. Keep the cache branch so
        -- any previously applied speed buff is actively removed.
        local cur = player.MoveSpeed or 1.0
        local base = cacheBase(cur, appliedSet.speed, baseSet.speed)
        baseSet.speed = base
        player.MoveSpeed = base
        appliedSet.speed = base

    elseif flag == CacheFlag.CACHE_SHOTSPEED then
        -- Shot speed no longer scales with energy. It entered damage through
        -- sqrt(SS), so every energy point was worth both +0.2 ATK and a
        -- multiplicative bump -- removing it drops full-energy DPS ~13%
        -- without touching the flat part of the curve.
        local cur = player.ShotSpeed or 1.0
        local base = cacheBase(cur, appliedSet.shotspeed, baseSet.shotspeed)
        baseSet.shotspeed = base
        player.ShotSpeed = base
        appliedSet.shotspeed = base

    elseif flag == CacheFlag.CACHE_LUCK then
        local cur = player.Luck or 0
        local base = cacheBase(cur, appliedSet.luck, baseSet.luck)
        baseSet.luck = base
        local target = base + 0.2 * stacks
        player.Luck = target
        appliedSet.luck = target

    elseif flag == CacheFlag.CACHE_FLYING then
        player.CanFly = true
    end
end

-- ============================================================ melee
local DIRECTION_VECTOR = {
    [Direction.LEFT]  = Vector(-1, 0),
    [Direction.UP]    = Vector(0, -1),
    [Direction.RIGHT] = Vector(1, 0),
    [Direction.DOWN]  = Vector(0, 1),
}

local function dirName(v)
    if math.abs(v.X) > math.abs(v.Y) then
        return v.X < 0 and "Left" or "Right"
    end
    return v.Y < 0 and "Up" or "Down"
end

-- The only grid types the claw may break (requirement 3).
local DESTRUCTIBLE_GRID = {
    [GridEntityType.GRID_ROCK]      = true,
    [GridEntityType.GRID_POOP]      = true,
    [GridEntityType.GRID_TNT]       = true,
    [GridEntityType.GRID_ROCK_BOMB] = true,
}
for _, name in ipairs({ "GRID_ROCK_ALT", "GRID_ROCK_SS", "GRID_ROCK_SPIKED", "GRID_ROCK_GOLD", "GRID_ROCK_ALT2" }) do
    if GridEntityType[name] then
        DESTRUCTIBLE_GRID[GridEntityType[name]] = true
    end
end

-- Fireplaces and poop are entities on many rooms, not grid tiles.
local BREAKABLE_ENTITY = {}
for _, name in ipairs({ "ENTITY_FIREPLACE", "ENTITY_POOP", "ENTITY_POOP_GOLDEN", "ENTITY_POOP_BLACK", "ENTITY_MOVABLE_TNT" }) do
    if EntityType[name] then
        BREAKABLE_ENTITY[EntityType[name]] = true
    end
end

function mod:GetReach(player)
    local tr = safe(function() return player.TearRange end) or BASE_TEAR_RANGE
    if tr <= 0 then tr = BASE_TEAR_RANGE end
    -- Stye / Blood Clot add range to the single eye; map it onto the claw so
    -- the same bonuses still extend the swing.
    local function has(id) return safe(function() return player:HasCollectible(id) end) == true end
    if has(731) then tr = tr + 3.25 end -- Stye
    if has(254) then tr = tr + 1.37 end -- Blood Clot
    local reach = BASE_REACH * (tr / BASE_TEAR_RANGE)
    -- Final hit distance (reach + 25) is floored at 60 px = 1.5 tiles,
    -- which is roughly the old 3.5-range feel.
    if reach + 25 < 60 then reach = MIN_REACH end
    -- Mega Mush triples the claw reach for as long as its effect is active.
    -- The swing visual, the hit test and the damage zone all read this value,
    -- so the whole swing grows with it.
    local effects = safe(function() return player:GetEffects() end)
    if effects and safe(function() return effects:HasCollectibleEffect(MEGA_MUSH_ID) end) == true then
        reach = reach * MEGA_RANGE_MULT
    end
    return reach
end

function mod:GetClawHitPoint(ent, origin, rx, ry)
    if not ent or not origin then return ent and ent.Position end
    local pos = ent.Position
    -- rx/ry come from GetClawTargets(): the collision ellipse does not change
    -- within a tick, and lingering-zone volleys would otherwise allocate 3 pcall
    -- closures per entity per zone just to read it.
    if not rx then
        local size = safe(function() return ent.Size end) or 0
        local sx = safe(function() return ent.SizeMulti.X end) or 1
        local sy = safe(function() return ent.SizeMulti.Y end) or 1
        if sx <= 0 then sx = 1 end
        if sy <= 0 then sy = 1 end
        rx = size > 0 and size * sx or 0
        ry = size > 0 and size * sy or 0
    end
    if rx <= 0 then return pos end
    local vx, vy = origin.X - pos.X, origin.Y - pos.Y
    local d = math.sqrt(vx * vx + vy * vy)
    if d < 0.01 then return pos end
    local ux, uy = vx / d, vy / d
    -- Radius of the enemy's collision ellipse in the direction of the claw.
    local rdir = 1.0 / math.sqrt((ux / rx) ^ 2 + (uy / ry) ^ 2)
    return pos + Vector(ux, uy) * rdir
end

function mod:HasMawRing(player)
    return safe(function() return player:HasCollectible(ID_MAW) end) == true
        or safe(function() return player:HasCollectible(ID_ATHAME) end) == true
end

function mod:SpawnMawRing(player, reach)
    if not player then return end
    local ring = safe(function()
        return Isaac.Spawn(EntityType.ENTITY_LASER, LaserVariant.THICK_RED,
            LaserSubType.LASER_SUBTYPE_RING_FOLLOW_PARENT,
            player.Position, Vector.Zero, player)
    end)
    if not ring then return end
    safe(function() ring:SetColor(Color(0.12, 0.0, 0.18, 1.0), 0, 99999, true, false) end)
    local dist = math.max(60, reach or 70) + 25
    safe(function() ring.MaxDistance = dist end)
    safe(function() ring.Radius = 12 end)
end

function mod:IsHoldingAttackItem(player)
    if safe(function() return player:IsHoldingItem() end) then return true end
    local sprite = player:GetSprite()
    local function isLift(name)
        name = (name or ""):lower()
        return name == "liftitem" or name == "holditem"
            or name == "pickup" or name == "pickup_online" or name:find("^pickupwalk") ~= nil
    end
    return sprite and (isLift(sprite:GetAnimation())
        or isLift(safe(function() return sprite:GetOverlayAnimation() end)))
end

function mod:HoldBlocksClaw(player)
    return player:GetData().zkHoldingClawFrame == Game():GetFrameCount()
        or self:IsHoldingAttackItem(player)
end

function mod:UpdateMawCharge(player)
    if not player or not self:IsZekrom(player) then return end
    local key = cid(player)
    if not self.mawCharge then self.mawCharge = {} end
    local held = self:IsShootHeld(player)
    if not self:HasMawRing(player) then
        self.mawCharge[key] = nil
        return
    end
    local now = (Game() and Game():GetFrameCount()) or 0
    if held then
        local st = self.mawCharge[key]
        if not st then
            self.mawCharge[key] = { start = now, ready = false }
        elseif not st.ready and now - st.start >= 70 then
            st.ready = true
        end
    else
        local st = self.mawCharge[key]
        self.mawCharge[key] = nil
        if st and st.ready then
            self:SpawnMawRing(player, self:GetReach(player))
            self:Log("Maw of the Void charged ring")
        end
    end
end


-- Fusion Bolt effects use engine-managed entities. Claws share the player render pass.
function mod:SpawnFlux(player, name, pos, sx, sy, angle, opacity)
    if not swingVariant or swingVariant <= 0 then self:ResolveTypes() end
    if not swingVariant or swingVariant <= 0 then return end
    local fx = safe(function()
        return Isaac.Spawn(EntityType.ENTITY_EFFECT, swingVariant, 0, pos, Vector.Zero, player)
    end)
    if not fx then return end
    local sprite = safe(function()
        fx.CollisionDamage = 0
        fx.DepthOffset = (name == "Strike" or name == "Link") and 20 or -1000
        local spr = fx:GetSprite()
        spr:Play(name, true)
        spr.Scale = Vector(sx, sy or sx)
        spr.FlipX = false
        spr.Rotation = angle or 0
        spr.PlaybackSpeed = 1
        spr.Color = Color(1, 1, 1, opacity or 1)
        return spr
    end)
    if not sprite then safe(function() fx:Remove() end) end
    return sprite
end

-- Screen pixels per world unit, independent of camera translation.
local function fluxScale(pos)
    return safe(function()
        return (Isaac.WorldToScreen(pos + Vector(100,0)) - Isaac.WorldToScreen(pos)):Length() / 100
    end) or 0.65
end

local gestures = "gfx/characters/gestures.anm2"

function mod:ClawColor(p,alpha)
    local c=safe(function() return p.TearColor end)
    if c and (c.R~=1 or c.G~=1 or c.B~=1 or (c.RO or 0)~=0 or (c.GO or 0)~=0 or (c.BO or 0)~=0) then
        return Color(c.R,c.G,c.B,alpha,c.RO or 0,c.GO or 0,c.BO or 0)
    end
    if p:HasCollectible(3) then return Color(.8,.4,1,alpha,.34,0,.12) end
    if p:HasCollectible(103) or p:HasCollectible(149) then return Color(.5,1,.35,alpha,.18,.25,0) end
    if p:HasCollectible(132) then return Color(1,.25,.28,alpha,.7,0,0) end
    return Color(1,1,1,alpha)
end

function mod:Contact(p,enemy,pos)
    local now=Game():GetFrameCount()
    local d=p:GetData()
    local hits=d.zkHits or {}
    d.zkHits=hits
    for i=#hits,1,-1 do
        local age=now-hits[i].time
        if age>=4 or age<0 then table.remove(hits,i)
        elseif hits[i].id==enemy.InitSeed or (hits[i].pos-pos):Length()<14 then return end
    end
    if #hits<4 then hits[#hits+1]={time=now,id=enemy.InitSeed,pos=pos} end
end

function mod:Gesture(name,frame,pos,scale,color)
    if not self:EnsureDrawSprite("detail",gestures) then return end
    local s=self.drawSprites.detail
    s:SetFrame(name,frame)
    s.Scale=Vector(scale,scale)
    s.Color=color or Color(1,1,1,1)
    s:Render(pos,Vector.Zero,Vector.Zero)
    return true
end

function mod:Details(p,anim,now,pos,scale,mega)
    local d=p:GetData()
    local dir=anim:match("Left") or anim:match("Right") or anim:match("Up$") or anim:match("^Head(Up)") or "Down"
    local j=math.floor(now/4)%4
    if d.zkBattery and not mega then
        self:Gesture("Core"..dir,j,pos,scale,Color(1,1,1,.64+.12*math.sin(now*.25)))
    end
    if d.zkLadder and not mega and now%18<8 then
        self:Gesture("Arc",math.floor(now%18/2),pos,scale,Color(1,1,1,.52))
    end
    if d.zkHits then
        for i=#d.zkHits,1,-1 do
            local h=d.zkHits[i]
            local age=now-h.time
            if age>=0 and age<4 then
                self:Gesture("Spark",age,Isaac.WorldToScreen(h.pos)-Vector(0,6),1,self:ClawColor(p,.86-age*.19))
            else table.remove(d.zkHits,i) end
        end
    end
end

-- Keep analog jitter near 45 degrees from alternating two cardinal poses.
-- This affects only the sprite, never the actual shot vector.
function mod:ChargeFacing(v, previous)
    if not v or v:Length()<.01 then return previous end
    if math.abs(math.abs(v.X)-math.abs(v.Y)) < .10*v:Length() then
        local horizontal=v.X<0 and "Left" or "Right"
        local vertical=v.Y<0 and "Up" or "Down"
        if previous==horizontal or previous==vertical then return previous end
    end
    return dirName(v)
end

function mod:MouthShot(p)
    if not p or not self:IsZekrom(p) or not self:HasClawOverride(p) then return end
    local d=p:GetData()
    local t=Game():GetFrameCount()
    -- Projectiles only signal firing. Even a delayed projectile, a laser
    -- segment or a returning ring cannot supply a new facing.
    if not d.zkFire or t-d.zkFire>5 or d.zkFire>t then
        d.zkDir=self:ChargeFacing(self:GetShootVector(p),d.zkDir)
        if not d.zkDir then return end
        d.zkFireDir,d.zkOpen,d.zkHeld=d.zkDir,t,nil
    end
    d.zkFire=t
end

function mod:UpdateExpression(p)
    local d=p:GetData()
    d.zkBattery=p:HasCollectible(ID_BATTERY)
    d.zkLadder=p:HasCollectible(ID_JACOBS_LADDER)
    d.zkPose=nil
    local key,now=cid(p),Game():GetFrameCount()
    if self:HasClawOverride(p) then
        local v=self:GetShootVector(p)
        d.zkDir=self:ChargeFacing(v,d.zkDir)
        local dir=d.zkDir
        if not dir then return end
        local q=safe(function()
            local w=p:GetWeapon(1)
            return w:GetCharge()/math.max(.001,w:GetMaxCharge())
        end) or 0
        local age=now-(d.zkFire or -100)
        if age>=0 and age<6 then
            -- The original directional Charge cells 0..9 contain the open jaw.
            local elapsed=math.max(0,now-(d.zkOpen or now))
            if elapsed>=6 and age<=1 and v then d.zkFireDir=dir end -- sustained, steerable shot
            d.zkPose={"Head"..(d.zkFireDir or dir).."Charge",math.min(9,elapsed)}
        elseif v or q>0 then
            d.zkHeld=d.zkHeld or now
            local progress=q>0 and q or (now-d.zkHeld)/math.max(4,3*(p.MaxFireDelay+1))
            d.zkPose={"Puff"..dir,math.min(5,math.max(0,math.floor(progress*6)))}
        else d.zkHeld=nil end
        return
    end
    d.zkFire,d.zkHeld,d.zkFireDir,d.zkDir=nil,nil,nil,nil
    local eye=self.curseEye[key]
    local state=eye or (not self.curseEyeQueue[key] and self.choc[key])
    if not state or not state.start or not state.dir then d.zkLiftDir=nil; return end
    local t=self:GetChocolateT(p)
    if t>=30 then return end
    local duration=eye and math.max(1,math.floor(2/t*60)) or 2*math.max(1,math.floor(75/t))
    local f=math.max(0,math.min(1,(now-state.start)/duration))
    d.zkLiftDir=self:ChargeFacing(state.dir,d.zkLiftDir) or dirName(state.dir)
    d.zkPose={"Lift"..d.zkLiftDir,math.floor(f*11),f==1}
end

function mod:Expression(p,name,frame,now)
    local n=(name or ""):lower()
    local tick = math.max(0, frame)
    if n == "pickup_online" then return "HoldOnline", math.min(74, tick) end
    if n == "pickup" then return "Hold", math.min(41, tick) end
    if n == "liftitem" then return "LiftItem", math.min(8, tick) end
    if n:find("^pickupwalk") or n == "holditem" then return "HoldItem", 0 end
    if n:find("happy") or n:find("thumbsup") then return "Happy", math.min(23, tick) end
    if n:find("sad") or n:find("thumbsdown") then return "Sad", math.min(26, tick) end
    local pose=p:GetData().zkPose
    if pose then
        local pulse=pose[3] and (.5+.5*math.cos(now*math.pi/4))
        return pose[1],pose[2],pulse and Color(1,1-.55*pulse,1-.55*pulse,1,.54*pulse,0,0)
    end
end

function mod:DrawStone(e,offset,tear)
    if not e.Visible or self:EndingGuardActive() then return end
    local owner
    if tear then
        local src=e.SpawnerEntity or e.Parent
        if not src then return end
        owner=src:ToPlayer() or self:FindFamiliarOwner(src:ToFamiliar())
    else owner=self:FindFamiliarOwner(e) end
    if not owner or not self:IsZekrom(owner) then return end
    local pos=Isaac.WorldToScreen(e.Position)+(offset or Vector.Zero)
    local h=tear and e.Height or -20
    local scale=tear and math.max(.5,math.min(2,e.Scale)) or 1
    if self:Gesture("Stone",0,pos+Vector(0,h*fluxScale(e.Position)),scale,Color(1,1,1,e.Color.A)) then
        return false
    end
end

function mod:SpawnSwing(player, dir, reach, origin)
    local data = player:GetData()
    local claws = data.zkSwings or {}
    data.zkSwings = claws
    local start = origin or player.Position
    local range = reach + 25
    local alpha = math.max(.4, math.min(1, 1 - (range - 160) / 600))
    local color = self:ClawColor(player, alpha)
    local suspended = self:HasAntiGravity(player)
    claws[#claws + 1] = {
        origin = Vector(start.X, start.Y),
        tip = start + dir * range,
        startFrame = Game():GetFrameCount(),
        duration = suspended and 54 or 7,
        animation = suspended and "Suspend" or "Swing",
        color = color,
        reflection = Color(color.R*.6, color.G*.8, color.B, color.A*.35,
            (color.RO or 0)*.35, (color.GO or 0)*.35, (color.BO or 0)*.35),
    }
end

function mod:GetClawBaseDamage(player)
    local dmg = (player.Damage or 3.5) * 2.5 - 1.0
    -- Single-eye items: the multipliers (155/731) already live in player.Damage
    -- via CACHE_DAMAGE, so only the flat bonuses are added here.
    local function has(id) return safe(function() return player:HasCollectible(id) end) == true end
    if has(154) then dmg = dmg + 2.5 end  -- Chemical Peel
    if has(254) then dmg = dmg + 1.25 end -- Blood Clot
    if dmg < 0 then dmg = 0 end
    return dmg
end

function mod:GetDeadEyeMultiplier(player)
    if not safe(function() return player:HasCollectible(373) end) then return 1.0 end
    local charge = safe(function() return player:GetDeadEyeCharge() end) or 0
    local mult = 1.0 + 0.125 * charge
    if mult > 2.0 then mult = 2.0 end
    return mult
end

-- Keep the engine's status roll per claw. Projectile movement, explosions,
-- multipliers, familiars and attached tears are resolved by their own paths.
local statusNames = {
    "TEAR_SLOW", "TEAR_POISON", "TEAR_FREEZE", "TEAR_CHARM", "TEAR_CONFUSION",
    "TEAR_FEAR", "TEAR_SHRINK", "TEAR_GISH", "TEAR_MIDAS", "TEAR_ICE",
    "TEAR_MAGNETIZE", "TEAR_BAIT", "TEAR_PERMANENT_CONFUSION",
}
mod.statusFallback = {
    TEAR_SLOW=3, TEAR_POISON=4, TEAR_FREEZE=5, TEAR_CHARM=13, TEAR_CONFUSION=14,
    TEAR_FEAR=20, TEAR_SHRINK=21, TEAR_GISH=32, TEAR_MIDAS=53, TEAR_ICE=65,
    TEAR_MAGNETIZE=66, TEAR_BAIT=67, TEAR_PERMANENT_CONFUSION=47,
}
local statusMask, emptyFlags

local function readClawFlags(player, customRoll)
    if not statusMask then
        emptyFlags = TearFlags.TEAR_SPECTRAL & ~TearFlags.TEAR_SPECTRAL
        statusMask = emptyFlags
        for _, name in ipairs(statusNames) do
            if TearFlags[name] then statusMask = statusMask | TearFlags[name] end
        end
    end
    local flags = player.TearFlags
    if not customRoll and player.GetTearHitParams then
        local params = safe(player.GetTearHitParams, player, WeaponType.WEAPON_TEARS, 1, 1, player)
        if params and params.TearFlags then flags = params.TearFlags end
    end
    flags = flags & statusMask
    if flags ~= emptyFlags then return flags end
end

local function deliverClawFlags(player, ent, flags, damage)
    local npc = ent:ToNPC()
    if not npc or not npc.ApplyTearflagEffects then return false end
    npc:ApplyTearflagEffects(ent.Position, flags, player, damage)
    return true
end

-- Inventory predicates may be shared by simultaneous claws. Luck rolls,
-- colours and hit parameters must remain independent.
function mod:ClawInventory(player)
    local frame = Game():GetFrameCount()
    local key = GetPtrHash(player)
    if self.clawInventoryFrame ~= frame then
        self.clawInventoryFrame, self.clawInventory = frame, {}
    end
    local held = self.clawInventory[key]
    if not held then
        held = {}
        self.clawInventory[key] = held
    end
    return held
end

function mod:RollClawProcs(player)
    local procs = {}
    local luck = safe(function() return player.Luck end) or 0
    local function roll(p)
        if p <= 0 then return false end
        if p > 1 then p = 1 end
        return math.random() < p
    end
    local held = self:ClawInventory(player)
    local function has(id)
        if held[id] == nil then held[id] = safe(player.HasCollectible, player, id) == true end
        return held[id]
    end

    if has(461) then -- Parasitoid
        procs[461] = roll(math.min(1 / math.max(1, 7 - math.floor(luck)), 0.5))
    end
    if has(217) then -- Mom's Wig
        procs[217] = roll(math.min(0.05 + luck * 0.01, 1.0))
    end
    if has(150) then -- Tough Love + Jaw Breaker
        local jaw = safe(function() return player:GetTrinketMultiplier(129) end) or 0
        local denom = 10
        if jaw >= 3 then denom = 3
        elseif jaw == 2 then denom = 5 end
        procs[150] = roll(math.min(1 / math.max(1, denom - math.floor(luck)), 1.0))
    end
    if has(443) then -- Apple!: 1 / max(1, 15 - luck), x4 damage
        procs[443] = roll(math.min(1 / math.max(1, 15 - math.floor(luck)), 1.0))
    end
    if has(257) then -- Fire Mind
        procs[257] = roll(math.min(1 / math.max(1, 10 - math.floor(luck * 0.7)), 1.0))
    end
    if has(374) then -- Holy Light
        procs[374] = roll(math.min(1 / math.max(1, 10 - math.floor(luck * 0.9)), 0.5))
    end
    if has(463) then -- Sulfuric Acid
        procs[463] = roll(0.10)
    end
    if has(496) then -- Euthanasia
        procs[496] = roll(math.min(1 / math.max(4, 30 - math.floor(luck * 2)), 1.0))
    end
    if has(503) then -- Little Horn
        procs[503] = roll(0.10)
    end
    if has(305) then -- Scorpio: guaranteed poison
        procs[305] = true
    end
    if has(553) then -- Mucormycosis: 25% sticky spore tear on hit
        procs[553] = roll(0.25)
    end
    if has(401) then -- Explosivo: 25% sticky explosive tear on hit
        procs[401] = roll(0.25)
    end
    if has(459) then -- Sinus Infection: 20% sticky booger tear on hit
        procs[459] = roll(0.20)
    end
    if has(ID_PLAYDOUGH_COOKIE) then -- Playdough Cookie: one colour per claw
        local color = math.random(COOKIE_COLOR_COUNT)
        -- Red has two outcomes in vanilla; resolve which one here so the damage
        -- calculation and the on-hit effect agree with each other.
        if color == COOKIE_RED_DMG and math.random() < 0.5 then
            color = COOKIE_RED_PETRIFY
        end
        procs[ID_PLAYDOUGH_COOKIE] = color
    end
    if has(ID_FRUIT_CAKE) then -- Fruit Cake: one random TearFlags value per claw
        -- flag 0 (TEAR_SPECTRAL) is a legal roll and 0 is truthy in Lua, so the
        -- "did this roll" check must key off the entry existing, not its value.
        procs[ID_FRUIT_CAKE] = math.random(0, FRUIT_CAKE_FLAG_MAX)
    end
    if safe(function() return player:HasPlayerForm(PlayerForm.PLAYERFORM_GUPPY) end) then
        procs.guppy = true
    end
    -- Cookie and Fruit Cake already roll in Lua. Reading static flags here
    -- avoids rolling those random items a second time through TearParams.
    local flags = safe(readClawFlags, player, has(ID_PLAYDOUGH_COOKIE) or has(ID_FRUIT_CAKE))
    if flags and (procs[305] or procs[463]) and TearFlags.TEAR_POISON then
        flags = flags & ~TearFlags.TEAR_POISON
    end
    if flags and flags ~= emptyFlags then procs.native = flags end
    return procs
end

function mod:ExplodeIpecac(player, pos, force)
    if not player or not pos then return end
    -- `force` lets Fruit Cake's bomb flags reuse this blast without owning
    -- Ipecac; every other caller still requires the item.
    if not force
        and not safe(function() return player:HasCollectible(ID_IPECAC) end) then
        return
    end
    safe(function()
        Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.BOMB_EXPLOSION, 0,
            pos, Vector.Zero, player)
    end)
    local dmg = math.max(1, math.floor(10 + 2 * (player.Damage or 3.5)))
    for _, ent in ipairs(self:GetCachedRoomEntities()) do
        if ent and ent:Exists() and not ent:IsDead()
            and safe(function() return ent:IsActiveEnemy(false) end)
            and safe(function() return ent:IsVulnerableEnemy() end)
            and not safe(function() return ent:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) end)
            and (ent.Position - pos):Length() <= 80 then
            safe(function() ent:TakeDamage(dmg, 0, EntityRef(player), 0) end)
            safe(function() ent:AddPoison(EntityRef(player), 90, 1) end)
        end
    end
    local brokeGrid = false
    for _, g in ipairs(self:GetCachedGrids()) do
        if g and g.grid and (g.pos - pos):Length() <= 80 then
            -- Hurt it rather than Destroy() it. Destroy() just removes the grid
            -- entity, which skips the per-type break logic: X Rocks (and the
            -- super/tinted variants) never get their payout and some rocks are
            -- simply left standing. HurtWithSource is the same call the claw
            -- itself uses, so every destructible type behaves identically.
            -- The DAMAGE_EXPLOSION flag matters: with flags = 0 some grid types
            -- do not register the hit at all, which is why the blast stopped
            -- breaking rocks entirely when this replaced Destroy().
            safe(function()
                local gt = g.grid:GetType()
                if gt ~= 0 then
                    g.grid:HurtWithSource(dmg, EntityRef(player),
                        DamageFlag.DAMAGE_EXPLOSION)
                    brokeGrid = true
                end
            end)
        end
    end
    -- These three obstacle classes are disjoint. Keep slot 6.9 immune.
    local slotType = (EntityType and EntityType.ENTITY_SLOT) or 6
    local shopType = (EntityType and EntityType.ENTITY_SHOPKEEPER) or 17
    for _, ent in ipairs(self:GetCachedRoomEntities()) do
        if ent and ent:Exists() and not ent:IsDead() then
            local kind = ent.Type
            local kill = kind == shopType or (kind == slotType and ent.Variant ~= 9)
            if (kill or BREAKABLE_ENTITY[kind]) and (ent.Position - pos):Length() <= 80 then
                if kill then
                    safe(function() ent:Kill() end)
                else
                    safe(function() ent:TakeDamage(dmg, 0, EntityRef(player), 0) end)
                end
            end
        end
    end
    -- Doors, including secret-room/bedroom/mineshaft entrances.
    local stage = safe(function() return Game():GetLevel():GetStage() end) or 1
    local onlySecretDoors = stage > 8
    local room = safe(function() return Game():GetRoom() end)
    if room and GridEntityType and GridEntityType.GRID_DOOR then
        local size = safe(function() return room:GetGridSize() end) or 0
        for i = 0, size - 1 do
            local grid = safe(function() return room:GetGridEntity(i) end)
            local gt = grid and safe(function() return grid:GetType() end)
            if gt == GridEntityType.GRID_DOOR then
                local gpos = safe(function() return room:GetGridPosition(i) end)
                if gpos and (gpos - pos):Length() <= 80 then
                    local door = safe(function() return grid:ToDoor() end)
                    if door then
                        local secret = safe(function() return door:IsBusted() end) == true
                        local targetType = safe(function() return door.TargetRoomType end)
                        if targetType and RoomType then
                            secret = secret
                                or targetType == RoomType.ROOM_SECRET
                                or targetType == RoomType.ROOM_ULTRASECRET
                        end
                        -- Stage > 8: only hidden-room doors can be blown open;
                        -- ordinary/closed and bedroom/mineshaft doors stay shut.
                        if (not onlySecretDoors) or secret then
                            safe(function() door:SetLocked(false) end)
                            safe(function() door:Open() end)
                        end
                    end
                end
            end
        end
    end
    -- Invalidate the grid cache only if this blast actually touched something.
    -- One claw hit can detonate several times (once per enemy struck), and an
    -- unconditional cacheFrame = -1 made each of those rescans the whole room.
    if brokeGrid then self.cacheFrame = -1 end

    -- Ipecac explosions are not friendly-fire safe: if Zekrom is inside the
    -- blast, take 1 point (half a heart) of self-damage. Host Hat and
    -- Pyromaniac make the player explosion-proof; Pyromaniac additionally
    -- heals half a red heart when the blast touches them (vanilla behaviour,
    -- which a manual blast has to reproduce itself).
    if (player.Position - pos):Length() <= 80 then
        local pyro = safe(function() return player:HasCollectible(ID_PYROMANIAC) end) == true
        local hostHat = safe(function() return player:HasCollectible(ID_HOST_HAT) end) == true
        if pyro or hostHat then
            -- Pyromaniac heals half a red heart only when a red container
            -- exists; GetMaxHearts is in half hearts, so 2 = one container.
            if pyro and (safe(function() return player:GetMaxHearts() end) or 0) >= 2 then
                safe(function() player:AddHearts(1) end)
            end
        else
            local selfDmg = ((player.Damage or 3.5) > 85) and 2 or 1
            safe(function() player:TakeDamage(selfDmg, 0, EntityRef(player), 0) end)
        end
    end
end

function mod:ExplodeIpecacAtWalls(player, claws, origin)
    if not player or not claws or #claws == 0 then return end
    if not safe(function() return player:HasCollectible(ID_IPECAC) end) then return end
    local room = safe(function() return Game():GetRoom() end)
    if not room then return end
    local tl = safe(function() return room:GetTopLeftPos() end)
    local gw = safe(function() return room:GetGridWidth() end) or 0
    local gh = safe(function() return room:GetGridHeight() end) or 0
    if not tl or gw <= 0 or gh <= 0 then return end
    local left, right = tl.X + 40, tl.X + gw * 40 - 40
    local top, bottom = tl.Y + 40, tl.Y + gh * 40 - 40
    for _, c in ipairs(claws) do
        local endPos = origin + c.dir * (c.reach + 25)
        if endPos.X <= left or endPos.X >= right or endPos.Y <= top or endPos.Y >= bottom then
            local x = math.max(left, math.min(right, endPos.X))
            local y = math.max(top, math.min(bottom, endPos.Y))
            self:ExplodeIpecac(player, Vector(x, y))
            return
        end
    end
end

-- Sad Bombs (c35) normally fires a ring of tears when its bomb explodes. The
-- native ring is suppressed along with the rest of the tear stream, and
-- keeping it alive through OnFireTear proved unreliable, so the ring is
-- reproduced as claws instead: 8 swing sprites plus one ring-shaped damage
-- pass (each enemy is hit once, not once per spoke).
function mod:SpawnClawRing(player, pos, count)
    if not player or not pos then return end
    count = count or 8
    local reach = self:GetReach(player)
    local dmg = self:GetClawBaseDamage(player)
    for i = 1, count do
        local a = (i - 1) / count * math.pi * 2
        local dir = Vector(math.cos(a), math.sin(a))
        self:SpawnSwing(player, dir, reach, pos)
    end
    for _, ent in ipairs(self:GetCachedRoomEntities()) do
        if ent and ent:Exists() and not ent:IsDead()
            and safe(function() return ent:IsActiveEnemy(false) end)
            and safe(function() return ent:IsVulnerableEnemy() end)
            and not safe(function() return ent:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) end)
            and (ent.Position - pos):Length() <= reach + 25 then
            safe(function() ent:TakeDamage(dmg, 0, EntityRef(player), 0) end)
        end
    end
end

-- Fires when an explosion deals its damage; Source is the bomb for real bombs.
-- Frame-keyed so a single explosion produces exactly one ring.
function mod:OnBombDamage(pos, source)
    if not pos then return end
    if not source or safe(function() return source.Type end) ~= EntityType.ENTITY_BOMB then
        return
    end
    local game = Game()
    if not game then return end
    local frame = (safe(function() return game:GetFrameCount() end)) or 0
    for i = 0, game:GetNumPlayers() - 1 do
        local player = safe(function() return Isaac.GetPlayer(i) end)
        if player and self:IsZekrom(player)
            and safe(function() return player:HasCollectible(35) end) == true then
            local key = cid(player)
            if self.sadBombFrame[key] ~= frame then
                self.sadBombFrame[key] = frame
                self:SpawnClawRing(player, pos)
            end
        end
    end
end

function mod:SpawnLittleHornHand(player, pos)
    if not player or not pos then return end
    -- Let the game's native Little Horn tear flag create the correct hand;
    -- spawning EffectVariant.BIG_HORN_HAND manually stayed dormant.
    local tear = safe(function()
        local e = Isaac.Spawn(EntityType.ENTITY_TEAR, TearVariant.BLUE, 0,
            pos, Vector.Zero, player)
        return e and e:ToTear()
    end)
    if tear then
        safe(function() tear.CollisionDamage = 0 end)
        -- Other player statuses already landed through the claw.
        safe(function() tear.TearFlags = TearFlags.TEAR_HORN end)
        -- This tear is only a carrier for the Little Horn hand effect.
        -- Hide it so the 0-damage trigger is not visibly flying around.
        safe(function() tear.Visible = false end)
        safe(function() tear:GetSprite().Visible = false end)
        safe(function() tear:GetSprite().Color = Color(0, 0, 0, 0) end)
    end
end

function mod:SpawnEuthanasiaRing(player, pos)
    if not player or not pos then return end
    for i = 1, 10 do
        local a = (i - 1) / 10 * math.pi * 2
        local v = Vector(math.cos(a), math.sin(a))
        local ent = safe(function()
            return Isaac.Spawn(EntityType.ENTITY_TEAR, TearVariant.BLUE, 0,
                pos, v * 8, player)
        end)
        local tear = ent and safe(function() return ent:ToTear() end)
        if tear then
            safe(function() tear.CollisionDamage = (player.Damage or 3.5) * 3.0 end)
            safe(function() tear.TearFlags = player.TearFlags end)
            -- Euthanasia's ring is black in vanilla; BLUE tears would show the
            -- default colour instead.
            safe(function() tear:SetColor(Color(0, 0, 0, 1, 0, 0, 0), 0, 0, true, true) end)
        end
    end
end

-- Sticky on-hit tears for Mucormycosis / Explosivo / Sinus Infection. Spawned
-- a few pixels short of the target and pushed into it, so the sticky flag
-- catches on the first collision instead of the tear drifting off.
function mod:SpawnOnHitTear(player, ent, variant, damage, tearFlag)
    if not player or not ent or not variant then return end
    local target = safe(function() return ent.Position end)
    if not target then return end
    local off = target - player.Position
    local dir = off:Length() > 0.01 and off:Normalized() or Vector(0, -1)
    local spawned = safe(function()
        return Isaac.Spawn(EntityType.ENTITY_TEAR, variant, 0,
            target - dir * 8, dir * 8, player)
    end)
    local tear = spawned and safe(function() return spawned:ToTear() end)
    if not tear then return end
    safe(function() tear.CollisionDamage = damage or 0 end)
    -- Attached tears must not reroll other on-hit effects.
    if tearFlag then safe(function() tear.TearFlags = tearFlag end) end
end

-- Applies one Playdough Cookie colour to a struck enemy. The red "double
-- damage" outcome is already applied in the damage sum, so it does nothing
-- here; that keeps the two paths from doubling twice.
function mod:ApplyClayCookie(player, ent, color)
    if not player or not ent or not color then return end
    local ref = EntityRef(player)
    if color == COOKIE_POISON then
        safe(function() ent:AddPoison(ref, 90, 1) end)
    elseif color == COOKIE_FEAR then
        safe(function() ent:AddFear(ref, 90) end)
    elseif color == COOKIE_CHARM then
        safe(function() ent:AddCharmed(ref, 90) end)
    elseif color == COOKIE_SLOW then
        -- Light blue: slow now, and freeze the corpse when it dies (FLAG_ICE is
        -- exactly "flagged to become frozen on death").
        safe(function()
            ent:AddSlowing(ref, 90, 0.5, Color(0.55, 0.85, 1.0, 1.0, 0, 0, 0))
        end)
        safe(function() ent:AddEntityFlags(EntityFlag.FLAG_ICE) end)
    elseif color == COOKIE_MARK then
        -- Orange: marked enemy is targeted by its neighbours.
        safe(function() ent:AddEntityFlags(EntityFlag.FLAG_BAITED) end)
    elseif color == COOKIE_FIRE then
        safe(function() ent:AddBurn(ref, 90, 1) end)
    elseif color == COOKIE_RED_PETRIFY then
        -- No native "petrify" API exists; a long freeze is the closest
        -- behaviour (immobile, cannot attack) and keeps the red split fair.
        safe(function() ent:AddFreeze(ref, 90) end)
    end
end

-- Fruit Cake on-hit effect. Bomb rolls are redirected to the Ipecac blast
-- (design decision, not vanilla). Flags that only describe a projectile in
-- flight (homing, bounce, piercing, spectral, orbit, spiral, split, ...) have
-- no meaning for an instant hit and are ignored, the same convention already
-- used for the Playdough Cookie colours.
function mod:ApplyFruitCakeFlag(player, ent, flag)
    if not player or not ent or flag == nil then return end
    if FRUIT_CAKE_BOMB_FLAGS[flag] then
        -- Every bomb flag collapses into the mod's claw-explosion behaviour.
        -- Forced because the roll must work without owning Ipecac.
        self:ExplodeIpecac(player, ent.Position, true)
        return
    end
    local ref = EntityRef(player)
    local pos = ent.Position
    if flag == 3 then -- TEAR_SLOW
        safe(function()
            ent:AddSlowing(ref, 90, 0.5, Color(0.55, 0.75, 1.0, 1.0, 0, 0, 0))
        end)
    elseif flag == 32 then -- TEAR_GISH (slow with a black tint)
        safe(function()
            ent:AddSlowing(ref, 90, 0.5, Color(0.2, 0.2, 0.2, 1.0, 0, 0, 0))
        end)
    elseif flag == 4 then -- TEAR_POISON
        safe(function() ent:AddPoison(ref, 90, 1) end)
    elseif flag == 5 then -- TEAR_FREEZE
        safe(function() ent:AddFreeze(ref, 90) end)
    elseif flag == 13 then -- TEAR_CHARM
        safe(function() ent:AddCharmed(ref, 90) end)
    elseif flag == 14 then -- TEAR_CONFUSION
        safe(function() ent:AddConfusion(ref, 90, true) end)
    elseif flag == 20 then -- TEAR_FEAR
        safe(function() ent:AddFear(ref, 90) end)
    elseif flag == 22 then -- TEAR_BURN
        safe(function() ent:AddBurn(ref, 90, 1) end)
    elseif flag == 21 or flag == 43 then -- TEAR_SHRINK / TEAR_GODS_FLESH
        safe(function() ent:AddShrink(ref, 90) end)
    elseif flag == 47 then -- TEAR_PERMANENT_CONFUSION
        safe(function() ent:AddConfusion(ref, 600, true) end)
    elseif flag == 53 then -- TEAR_MIDAS
        safe(function() ent:AddMidasFreeze(ref, 90) end)
    elseif flag == 65 then -- TEAR_ICE: flagged to freeze on death
        safe(function() ent:AddEntityFlags(EntityFlag.FLAG_ICE) end)
    elseif flag == 66 then -- TEAR_MAGNETIZE
        safe(function() ent:AddEntityFlags(EntityFlag.FLAG_MAGNETIZED) end)
    elseif flag == 67 then -- TEAR_BAIT
        safe(function() ent:AddEntityFlags(EntityFlag.FLAG_BAITED) end)
    elseif flag == 11 then -- TEAR_MULLIGAN: blue fly on hit
        safe(function()
            Isaac.Spawn(EntityType.ENTITY_FAMILIAR, FamiliarVariant.BLUE_FLY, 0,
                pos, Vector.Zero, player)
        end)
    elseif flag == 48 then -- TEAR_BOOGER
        self:SpawnOnHitTear(player, ent, 26, 0, TearFlags.TEAR_BOOGER)
    elseif flag == 77 then -- TEAR_SPORE
        self:SpawnOnHitTear(player, ent, 48, 0, TearFlags.TEAR_SPORE)
    elseif flag == 33 then -- TEAR_MYSTERIOUS_LIQUID_CREEP
        safe(function()
            Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.CREEP_GREEN, 0,
                pos, Vector.Zero, player)
        end)
    elseif flag == 39 then -- TEAR_LIGHT_FROM_HEAVEN
        safe(function()
            Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.LIGHT, 0,
                pos, Vector.Zero, player)
        end)
    elseif flag == 55 then -- TEAR_JACOBS
        self:ChainLightning(player, pos)
    elseif flag == 56 then -- TEAR_HORN
        self:SpawnLittleHornHand(player, pos)
    elseif flag == 76 then -- TEAR_RIFT
        safe(function()
            Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.BLACK_HOLE, 0,
                pos, Vector.Zero, player)
        end)
    elseif flag == 24 or flag == 64 then -- TEAR_KNOCKBACK / TEAR_PUNCH
        local off = pos - player.Position
        if off:Length() > 0.01 then
            local push = off:Normalized() * 8
            safe(function() ent.Velocity = ent.Velocity + push end)
        end
    end
    -- Remaining rolls are projectile-only or intentionally unimplemented on an
    -- instant hit; they simply produce no effect.
end

function mod:ApplyClawProcs(player, ent, procs, spawned, dmg, skipDirectDamage)
    if not ent or not procs then return end
    local pos = ent.Position
    if procs.native then
        local ok = safe(deliverClawFlags, player, ent, procs.native, dmg or player.Damage or 3.5)
        if not ok then
            -- Older builds can still deliver these statuses without a tear.
            for _, name in ipairs(statusNames) do
                local flag = TearFlags[name]
                if flag and (procs.native & flag) ~= emptyFlags then
                    self:ApplyFruitCakeFlag(player, ent, self.statusFallback[name])
                end
            end
        end
    end
    local function spawnFamiliar(variant)
        safe(function()
            Isaac.Spawn(EntityType.ENTITY_FAMILIAR, variant, 0, pos, Vector.Zero, player)
        end)
    end

    if procs[257] then -- Fire Mind
        safe(function() ent:AddBurn(EntityRef(player), 90, 1) end)
        if not skipDirectDamage then
            safe(function() ent:TakeDamage(dmg, 0, EntityRef(player), 0) end)
        end
    end
    if procs[305] or procs[463] then -- Scorpio / Sulfuric Acid
        safe(function() ent:AddPoison(EntityRef(player), 60, 1) end)
    end
    if procs[374] then -- Holy Light
        if not skipDirectDamage then
            safe(function() ent:TakeDamage(dmg * 3.0, 0, EntityRef(player), 0) end)
        end
        safe(function()
            Isaac.Spawn(EntityType.ENTITY_EFFECT, EffectVariant.LIGHT, 0, pos, Vector.Zero, player)
        end)
    end
    if procs[496] then -- Euthanasia
        if not skipDirectDamage then
            local boss = safe(function() return ent:IsBoss() end)
            local amount = boss and dmg * 3.0 or 999999
            safe(function() ent:TakeDamage(amount, 0, EntityRef(player), 0) end)
        end
        self:SpawnEuthanasiaRing(player, ent.Position)
    end
    if procs[503] and not spawned[503] then -- Little Horn black hole
        spawned[503] = true
        self:SpawnLittleHornHand(player, pos)
    end
    if procs[461] then spawnFamiliar(FamiliarVariant.BLUE_SPIDER) end -- Parasitoid
    if procs[217] then spawnFamiliar(FamiliarVariant.BLUE_SPIDER) end -- Mom's Wig
    if procs.guppy then spawnFamiliar(FamiliarVariant.BLUE_FLY) end -- Guppy
    if procs[553] then -- Mucormycosis
        self:SpawnOnHitTear(player, ent, 48, 0, TearFlags.TEAR_SPORE)
    end
    if procs[401] then -- Explosivo
        self:SpawnOnHitTear(player, ent, 19, (player.Damage or 3.5) * 1.0,
            TearFlags.TEAR_STICKY)
    end
    if procs[459] then -- Sinus Infection
        self:SpawnOnHitTear(player, ent, 26, 0, TearFlags.TEAR_BOOGER)
    end
    if procs[ID_PLAYDOUGH_COOKIE] then -- Playdough Cookie
        self:ApplyClayCookie(player, ent, procs[ID_PLAYDOUGH_COOKIE])
    end
    if procs[ID_FRUIT_CAKE] ~= nil then -- Fruit Cake
        self:ApplyFruitCakeFlag(player, ent, procs[ID_FRUIT_CAKE])
    end
end

function mod:ApplyClawProcAggregate(player, ent, agg, spawned, total)
    -- The volley already included all direct bonuses and executions.
    self:ApplyClawProcs(player, ent, agg, spawned, total, true)
end

function mod:GetCachedRoomEntities()
    local frame = (Game() and Game():GetFrameCount()) or 0
    if self.cacheFrame ~= frame then
        self.cacheFrame = frame
        self.cacheEntities = safe(function() return Isaac.GetRoomEntities() end) or {}
        self.cacheGrids = nil
        self.clawTargets = nil
    end
    return self.cacheEntities
end

function mod:GetCachedGrids()
    local frame = (Game() and Game():GetFrameCount()) or 0
    if self.cacheFrame ~= frame then
        self.cacheFrame = frame
        self.cacheEntities = safe(function() return Isaac.GetRoomEntities() end) or {}
        self.cacheGrids = nil
        self.clawTargets = nil
    end
    if self.cacheGrids then return self.cacheGrids end
    local grids = {}
    local room = safe(function() return Game():GetRoom() end)
    if room then
        local size = safe(function() return room:GetGridSize() end) or 0
        for i = 0, size - 1 do
            local grid = safe(function() return room:GetGridEntity(i) end)
            if grid then
                local gt = safe(function() return grid:GetType() end)
                if gt and DESTRUCTIBLE_GRID[gt] then
                    local gpos = safe(function() return room:GetGridPosition(i) end)
                    if gpos then grids[#grids + 1] = { grid = grid, pos = gpos } end
                end
            end
        end
    end
    self.cacheGrids = grids
    return grids
end

-- Per-tick cache of "entities a claw can hit", plus the collision-ellipse radii
-- GetClawHitPoint needs. Those three predicates and the size fields are static
-- within one tick, but UpdateLingeringClaws calls MeleeHitVolley once per
-- lingering zone, so without this the same entity pays 6 pcall closures again
-- for every zone (measured: 8.2 ms/tick with Anti-Gravity + Almond Milk).
-- Liveness (Exists/IsDead) is deliberately NOT cached: callers still check it
-- per zone so a target killed by an earlier zone is never hit twice.
-- The radii are kept in flat maps (no per-entity tables) to add no new garbage.
function mod:GetClawTargets()
    local frame = (Game() and Game():GetFrameCount()) or 0
    local cached = self.clawTargets
    if cached and cached.frame == frame then return cached end
    local valid, rx, ry = {}, {}, {}
    local ents, nValid = self:GetCachedRoomEntities(), 0
    for _, ent in ipairs(ents) do
        if ent and ent:Exists() and not ent:IsDead() then
            local isEnemy = safe(function() return ent:IsActiveEnemy(false) end)
            if isEnemy and safe(function() return ent:IsVulnerableEnemy() end)
                and not safe(function() return ent:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) end) then
                local size = safe(function() return ent.Size end) or 0
                local sx = safe(function() return ent.SizeMulti.X end) or 1
                local sy = safe(function() return ent.SizeMulti.Y end) or 1
                if sx <= 0 then sx = 1 end
                if sy <= 0 then sy = 1 end
                local ptr = GetPtrHash(ent)
                valid[ptr] = true
                nValid = nValid + 1
                if size > 0 then
                    rx[ptr] = size * sx
                    ry[ptr] = size * sy
                else
                    rx[ptr] = 0
                    ry[ptr] = 0
                end
            end
        end
    end
    -- Sizes of the two populations. Reading them costs nothing here (the loop
    -- already ran) and answers "how much of the room scan is wasted work".
    self.roomEntityCount = #ents
    self.clawTargetCount = nValid
    cached = { frame = frame, valid = valid, rx = rx, ry = ry }
    self.clawTargets = cached
    return cached
end

function mod:DestroyHostileTears(player, claws, originPos)
    if not (safe(function() return player:HasCollectible(ID_LOST_CONTACT) end)
        or safe(function() return player:HasCollectible(ID_TECH) end)) then
        return 0
    end
    local destroyed = 0
    for _, ent in ipairs(self:GetCachedRoomEntities()) do
        -- Enemy tears/projectiles are EntityType 9 (ENTITY_PROJECTILE),
        -- not the player tear type 2. All 9.* projectiles are hostile.
        if ent and ent:Exists() and ent.Type == EntityType.ENTITY_PROJECTILE then
            local hostile = true
            if hostile then
                local off = ent.Position - originPos
                local dist = off:Length()
                local nx, ny = 0, 0
                if dist > 0.01 then nx, ny = off.X / dist, off.Y / dist end
                for _, c in ipairs(claws) do
                    local dot = dist > 0.01 and (c.dir.X * nx + c.dir.Y * ny) or 0
                    if dist <= c.reach + 25 and (dot > 0.25 or dist < 50) then
                        safe(function() ent:Remove() end)
                        destroyed = destroyed + 1
                        break
                    end
                end
            end
        end
    end
    return destroyed
end

function mod:MeleeHitVolley(player, claws, origin, enemiesOnly)
    if not player or not claws or #claws == 0 then return end
    local originPos = origin or player.Position
    local deadEye = self:GetDeadEyeMultiplier(player)
    local destroyedTears = 0
    if not enemiesOnly then
        destroyedTears = self:DestroyHostileTears(player, claws, originPos)
    end
    local hasIpecac = safe(function() return player:HasCollectible(ID_IPECAC) end) == true
    local techMult = 1.0
    if destroyedTears > 0 and safe(function() return player:HasCollectible(ID_TECH) end) then
        techMult = 2.0
    end
    local popMult = safe(function() return player:HasCollectible(ID_POP) end) and 3.0 or 1.0
    local attackMult = techMult * popMult
    local sharedSpawned = {}
    local ring = self.rings[cid(player)]
    local frame = (Game() and Game():GetFrameCount()) or 0
    local function ringMult(pos)
        if ring and frame <= ring.untilFrame and (pos - ring.pos):Length() <= ring.radius then
            return 1.5
        end
        return 1.0
    end

    local clawTargets = self:GetClawTargets()
    for _, ent in ipairs(self:GetCachedRoomEntities()) do
        if ent and ent:Exists() and not ent:IsDead() then
            -- validity + collision ellipse come from the per-tick cache instead
            -- of 6 pcall closures per entity per lingering zone.
            local ptr = GetPtrHash(ent)
            if clawTargets.valid[ptr] then
                local hitPoint = self:GetClawHitPoint(ent, originPos,
                    clawTargets.rx[ptr], clawTargets.ry[ptr])
                local off = hitPoint - originPos
                local dist = off:Length()
                local nx, ny = 0, 0
                if dist > 0.01 then nx, ny = off.X / dist, off.Y / dist end
                local rm = ringMult(ent.Position)
                local total = 0
                local euthanasia = false
                local boss = safe(function() return ent:IsBoss() end)
                local agg = {}
                local hitClaws = {}
                for _, c in ipairs(claws) do
                    local dot = dist > 0.01 and (c.dir.X * nx + c.dir.Y * ny) or 0
                    if (not c.hitTargets or not c.hitTargets[ptr])
                        and dist <= c.reach + 25 and (dot > 0.25 or dist < 50) then
                        c.hit = true
                        hitClaws[#hitClaws + 1] = c
                        local dmg = c.damage * deadEye * rm * attackMult
                        if c.procs[443] then dmg = dmg * 4.0 end
                        if c.procs[150] then dmg = dmg * 3.2 end
                        if c.procs[ID_PLAYDOUGH_COOKIE] == COOKIE_RED_DMG then
                            dmg = dmg * 2.0
                        end
                        total = total + dmg
                        if c.procs[257] then total = total + dmg end
                        if c.procs[374] then total = total + dmg * 3.0 end
                        if c.procs[496] then
                            if boss then total = total + dmg * 3.0 else euthanasia = true end
                        end
                        for id, on in pairs(c.procs) do
                            -- Playdough Cookie stores a colour and Fruit Cake a
                            -- TearFlags value; summing either would turn the
                            -- roll into a count and lose which effect it was.
                            if id == "native" then
                                agg.native = agg.native and (agg.native | on) or on
                            elseif on and id ~= ID_PLAYDOUGH_COOKIE
                                and id ~= ID_FRUIT_CAKE then
                                agg[id] = (agg[id] or 0) + 1
                            end
                        end
                        if c.procs[ID_PLAYDOUGH_COOKIE] and not agg[ID_PLAYDOUGH_COOKIE] then
                            agg[ID_PLAYDOUGH_COOKIE] = c.procs[ID_PLAYDOUGH_COOKIE]
                        end
                        if c.procs[ID_FRUIT_CAKE] ~= nil and agg[ID_FRUIT_CAKE] == nil then
                            agg[ID_FRUIT_CAKE] = c.procs[ID_FRUIT_CAKE]
                        end
                    end
                end
                if total > 0 then
                    for _, c in ipairs(hitClaws) do
                        if c.hitTargets then c.hitTargets[ptr] = true end
                    end
                    self.clawKillMarks[GetPtrHash(ent)] = { player = player,
                        frame = (Game() and Game():GetFrameCount()) or 0 }
                    self:Contact(player,ent,hitPoint)
                    safe(function() ent:TakeDamage(total, 0, EntityRef(player), 0) end)
                end
                if euthanasia then
                    safe(function() ent:TakeDamage(999999, 0, EntityRef(player), 0) end)
                end
                if next(agg) then
                    self:ApplyClawProcAggregate(player, ent, agg, sharedSpawned, total)
                end
                if total > 0 then
                    self:ExplodeIpecac(player, ent.Position)
                    self:ChainLightning(player, ent.Position)
                    self:MaybeDropKeeperCoin(player, ent.Position)
                end
            end
        end
    end

    if not enemiesOnly then
    for _, ent in ipairs(self:GetCachedRoomEntities()) do
        if ent and ent:Exists() and not ent:IsDead() and BREAKABLE_ENTITY[ent.Type] then
            local off = ent.Position - originPos
            local dist = off:Length()
            local nx, ny = 0, 0
            if dist > 0.01 then nx, ny = off.X / dist, off.Y / dist end
            local total = 0
            for _, c in ipairs(claws) do
                local dot = dist > 0.01 and (c.dir.X * nx + c.dir.Y * ny) or 0
                if dist <= c.reach + 25 and (dot > 0.25 or dist < 50) then
                    c.hit = true
                    total = total + math.max(1, math.floor(c.damage * deadEye * attackMult))
                end
            end
            if total > 0 then
                safe(function() ent:TakeDamage(total, 0, EntityRef(player), 0) end)
            end
        end
    end

    -- Grid obstacles (poop, TNT, rocks) are GridEntity, not Entity, so this
    -- loop is the only place they can be hit. It used to be gated on Ipecac,
    -- which meant a Zekrom without the item could not break a single poop or
    -- TNT with the claw at all. The claw itself breaks them now.
    for _, g in ipairs(self:GetCachedGrids()) do
        local off = g.pos - originPos
        local dist = off:Length()
        local nx, ny = 0, 0
        if dist > 0.01 then nx, ny = off.X / dist, off.Y / dist end
        local total = 0
        for _, c in ipairs(claws) do
            local dot = dist > 0.01 and (c.dir.X * nx + c.dir.Y * ny) or 0
            if dist <= c.reach + 25 and (dot > 0.25 or dist < 50) then
                c.hit = true
                total = total + math.max(1, math.floor(c.damage * deadEye * attackMult))
            end
        end
        if total > 0 then
            safe(function() g.grid:HurtWithSource(total, EntityRef(player)) end)
        end
    end

    end
    if not enemiesOnly and hasIpecac then
        self:ExplodeIpecacAtWalls(player, claws, originPos)
    end
end

function mod:MeleeHit(player, dir, reach, damageOverride, origin)
    -- Claw damage is 300% of the (already-multiplied) player damage, unless a
    -- damage override is supplied (Mom's Knife damage-over-time ticks).
    local baseDmg = damageOverride or self:GetClawBaseDamage(player)
    baseDmg = baseDmg * self:GetDeadEyeMultiplier(player)
    local originPos = origin or player.Position
    local hit = false
    local ring = self.rings[cid(player)]
    local frame = (Game() and Game():GetFrameCount()) or 0
    local procs = self:RollClawProcs(player)
    local procSpawned = {}

    local function damageMultFor(pos)
        if ring and frame <= ring.untilFrame then
            if (pos - ring.pos):Length() <= ring.radius then
                return 1.5
            end
        end
        return 1.0
    end

    -- Take one live snapshot per strike, including spawns since the tick cache.
    local strikeEntities = safe(function() return Isaac.GetRoomEntities() end) or {}
    local clawTargets = self:GetClawTargets()
    for _, ent in ipairs(strikeEntities) do
        if ent and ent:Exists() and not ent:IsDead() then
            -- Fast path from the per-tick cache; an entity that appeared mid-tick
            -- falls back to the original per-entity predicates.
            local ptr = GetPtrHash(ent)
            local crx, cry, target
            if clawTargets.valid[ptr] then
                target = true
                crx, cry = clawTargets.rx[ptr], clawTargets.ry[ptr]
            else
                target = safe(function() return ent:IsActiveEnemy(false) end)
                    and safe(function() return ent:IsVulnerableEnemy() end)
                    and not safe(function() return ent:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) end)
            end
            if target then
                local hitPoint = self:GetClawHitPoint(ent, originPos, crx, cry)
                local off = hitPoint - originPos
                local dist = off:Length()
                if dist <= reach + 25 then
                    local dot = 0
                    if dist > 0.01 then dot = dir:Dot(off * (1 / dist)) end
                    if dot > 0.25 or dist < 50 then
                        hit = true
                        local dmg = baseDmg * damageMultFor(ent.Position)
                        if procs[443] then dmg = dmg * 4.0 end -- Apple!
                        if procs[150] then dmg = dmg * 3.2 end -- Tough Love
                        if procs[ID_PLAYDOUGH_COOKIE] == COOKIE_RED_DMG then
                            dmg = dmg * 2.0 -- Playdough Cookie red
                        end
                        self.clawKillMarks[ptr] = { player = player,
                            frame = (Game() and Game():GetFrameCount()) or 0 }
                        self:Contact(player,ent,hitPoint)
                        safe(function() ent:TakeDamage(dmg, 0, EntityRef(player), 0) end)
                        self:ApplyClawProcs(player, ent, procs, procSpawned, dmg)
                        self:ExplodeIpecac(player, ent.Position)
                        self:MaybeDropKeeperCoin(player, ent.Position)
                    end
                end
            end
        end
    end

    -- Destructible entities: fireplaces, poop and similar obstacles.
    for _, ent in ipairs(strikeEntities) do
        if ent and ent:Exists() and not ent:IsDead() and BREAKABLE_ENTITY[ent.Type] then
            local off = ent.Position - originPos
            local dist = off:Length()
            if dist <= reach + 25 then
                local dot = 0
                if dist > 0.01 then dot = dir:Dot(off * (1 / dist)) end
                if dot > 0.25 or dist < 50 then
                    hit = true
                    safe(function()
                        ent:TakeDamage(math.max(1, math.floor(baseDmg)), 0, EntityRef(player), 0)
                    end)
                end
            end
        end
    end

    -- Destructible grid objects. Iterate the cached list instead of walking every
    -- grid index in the room: GetCachedGrids already filters to DESTRUCTIBLE_GRID
    -- and is built once per tick, whereas the old loop called GetGridEntity for
    -- every tile (each wrapped in its own pcall) on every swing.
    for _, g in ipairs(self:GetCachedGrids()) do
        local off = g.pos - originPos
        local dist = off:Length()
        if dist <= reach + 25 then
            local dot = 0
            if dist > 0.01 then dot = dir:Dot(off * (1 / dist)) end
            if dot > 0.25 or dist < 50 then
                hit = true
                safe(function()
                    g.grid:HurtWithSource(math.max(1, math.floor(baseDmg)), EntityRef(player))
                end)
            end
        end
    end
    self:ExplodeIpecacAtWalls(player, { { dir = dir, reach = reach } }, originPos)
    return hit
end

function mod:UpdateDeadEye(player, hit)
    if not safe(function() return player:HasCollectible(373) end) then return end
    safe(function()
        if hit then
            player:AddDeadEyeCharge()
        else
            player:ClearDeadEyeCharge(true)
        end
        player:AddCacheFlags(CacheFlag.CACHE_DAMAGE)
        player:EvaluateItems()
    end)
end

function mod:DoSwing(player, dir, knifeTickMult, skipHit, skipMaw)
    local reach = self:GetReach(player)

    -- Attack animation follows the old mod: alternate Shoot / ShootB claws,
    -- direction from the swing, duration clamped from the player's fire delay.
    local cidv = cid(player)
    local life = math.floor((player.MaxFireDelay or 10) + 0.5)
    life = math.max(6, math.min(16, life))
    local now = (Game() and Game():GetFrameCount()) or 0
    self.attackStart[cidv] = now
    self.attackUntil[cidv] = now + life
    self.attackLife[cidv] = life
    self.attackDir[cidv] = dirName(dir)
    self.clawToggle[cidv] = not self.clawToggle[cidv]
    self.attackAnim[cidv] = self.clawToggle[cidv] and "Shoot" or "ShootB"

    self:SpawnSwing(player, dir, reach)
    if knifeTickMult then
        self:StartKnifeDot(player, dir, reach, knifeTickMult)
    elseif not skipHit then
        local hit = self:MeleeHit(player, dir, reach)
        self:UpdateDeadEye(player, hit)
    end
end

function mod:AddKnifeVolley(player, dir)
    local key = cid(player)
    local frame = (Game() and Game():GetFrameCount()) or 0
    local pending = self.knifeVolley[key]
    if not pending or pending.frame ~= frame then
        pending = { player = player, count = 0, dir = dir, frame = frame }
        self.knifeVolley[key] = pending
    end
    pending.count = pending.count + 1
end

function mod:HideMomKnifeWeapon(player)
    local weapon = safe(function() return player:GetWeapon(1) end)
    if not weapon then return end
    local wt = safe(function() return weapon:GetWeaponType() end)
    if wt ~= WeaponType.WEAPON_KNIFE then return end
    safe(function() weapon:SetCharge(0) end)
    local main = safe(function() return weapon:GetMainEntity() end)
    if main and safe(function() return main:Exists() end) then
        safe(function() main.Visible = false end)
        safe(function() main:SetColor(Color(0, 0, 0, 0), 0, 99999, true, false) end)
    end
end

function mod:OnPrePlayerUpdate(player)
    if self:EndingGuardActive() then return end
    if not player or not self:IsZekrom(player) then return end
    if not self.trisagionMode then self.trisagionMode = {} end
    local key = cid(player)
    local n = safe(function() return player:GetCollectibleNum(114) end) or 0
    local hasSword = safe(function() return player:HasCollectible(ID_SPIRIT_SWORD) end) == true
    local knifeTechX = (not hasSword) and self:HasKnifeTechX(player)
    if self.momKnifeMode[key] and (n <= 0 or knifeTechX) then
        self.momKnifeMode[key], self.momKnifeCount[key] = nil, nil
        safe(function() player:EnableWeaponType(WeaponType.WEAPON_KNIFE, true) end)
        if not self.spiritSwordMode[key] and not self.trisagionMode[key] then
            safe(function() player:EnableWeaponType(WeaponType.WEAPON_TEARS, true) end)
        end
    end
    local hasTrisagion = safe(function() return player:HasCollectible(ID_TRISAGION) end) == true
    local clawActive = not self:HasClawOverride(player, hasSword)
    if hasSword then
        safe(function() player:EnableWeaponType(WeaponType.WEAPON_SPIRIT_SWORD, false) end)
        safe(function() player:EnableWeaponType(WeaponType.WEAPON_TEARS, false) end)
        self.spiritSwordMode[key] = true
    elseif self.spiritSwordMode[key] then
        self.spiritSwordMode[key] = nil
        safe(function() player:EnableWeaponType(WeaponType.WEAPON_SPIRIT_SWORD, true) end)
        if not self.momKnifeMode[key] and not self.trisagionMode[key] then
            safe(function() player:EnableWeaponType(WeaponType.WEAPON_TEARS, true) end)
        end
    end

    if hasTrisagion and clawActive then
        safe(function() player:EnableWeaponType(WeaponType.WEAPON_TEARS, false) end)
        self.trisagionMode[key] = true
    elseif self.trisagionMode[key] then
        self.trisagionMode[key] = nil
        if not self.momKnifeMode[key] and not self.spiritSwordMode[key] then
            safe(function() player:EnableWeaponType(WeaponType.WEAPON_TEARS, true) end)
        end
    end

    if clawActive then
        safe(function() player:EnableWeaponType(WeaponType.WEAPON_TEARS, false) end)
        self.tearsDisabled[key] = true
    elseif self.tearsDisabled[key] then
        self.tearsDisabled[key] = nil
        if not self.momKnifeMode[key] and not self.spiritSwordMode[key]
            and not self.trisagionMode[key] then
            safe(function() player:EnableWeaponType(WeaponType.WEAPON_TEARS, true) end)
        end
    end

    local hasTech = safe(function() return player:HasCollectible(68) end) == true
    if hasTech and clawActive then
        safe(function() player:EnableWeaponType(WeaponType.WEAPON_LASER, false) end)
        self.techLaserDisabled[key] = true
    elseif self.techLaserDisabled[key] then
        self.techLaserDisabled[key] = nil
        if not self.momKnifeMode[key] and not self.spiritSwordMode[key]
            and not self.trisagionMode[key] then
            safe(function() player:EnableWeaponType(WeaponType.WEAPON_LASER, true) end)
        end
    end

    -- Monstro's Lung is covered by the claw, so the game's own charge-up is
    -- switched off and the claw is the only attack. Restored as soon as the
    -- claw stops covering Lung (native override, Spirit Sword, or item lost).
    local lungWeapon = WeaponType and WeaponType.WEAPON_MONSTROS_LUNGS
    if lungWeapon then
        if clawActive and not hasSword and safe(function() return player:HasCollectible(ID_MONSTROS_LUNG) end) then
            safe(function() player:EnableWeaponType(lungWeapon, false) end)
            self.lungDisabled[key] = true
        elseif self.lungDisabled[key] then
            self.lungDisabled[key] = nil
            safe(function() player:EnableWeaponType(lungWeapon, true) end)
        end
    end

    if n <= 0 then return end
    -- With Tech X the game's own Mom's Knife throw (and its Tech X laser ring)
    -- stays enabled: the knife, charge bar and ring are the real thing and
    -- the claw stays out of the way (see HasClawOverride).
    if knifeTechX then return end
    -- Inject before the vanilla weapon update so the held knife never renders.
    safe(function() player:EnableWeaponType(WeaponType.WEAPON_KNIFE, false) end)
    safe(function() player:EnableWeaponType(WeaponType.WEAPON_TEARS, false) end)
    self:HideMomKnifeWeapon(player)
end

function mod:UpdateMomKnifeState(player)
    local key = cid(player)
    local n = safe(function() return player:GetCollectibleNum(114) end) or 0
    local hasSword = safe(function() return player:HasCollectible(ID_SPIRIT_SWORD) end) == true
    local knifeTechX = (not hasSword) and self:HasKnifeTechX(player)
    if n > 0 and not knifeTechX then
        self.momKnifeCount[key] = n
        self.momKnifeMode[key] = true
    elseif self.momKnifeMode[key] then
        self.momKnifeMode[key], self.momKnifeCount[key] = nil, nil
        safe(function() player:EnableWeaponType(WeaponType.WEAPON_KNIFE, true) end)
        if not self.spiritSwordMode[key] and not self.trisagionMode[key] then
            safe(function() player:EnableWeaponType(WeaponType.WEAPON_TEARS, true) end)
        end
        return
    end
    if not self.momKnifeMode[key] then return end

    safe(function() player:EnableWeaponType(WeaponType.WEAPON_KNIFE, false) end)
    safe(function() player:EnableWeaponType(WeaponType.WEAPON_TEARS, false) end)

    self:HideMomKnifeWeapon(player)
end

function mod:OnKnifeInitOrUpdate(knife)
    if self:EndingGuardActive() then return end
    if not knife then return end
    local spawner = safe(function() return knife.SpawnerEntity end)
    local player = spawner and safe(function() return spawner:ToPlayer() end)
    if not player then
        player = safe(function() return knife:GetPlayer() end)
    end
    if not player or not self:IsZekrom(player) then return end
    if not self.momKnifeMode[cid(player)] then return end
    safe(function() knife.Visible = false end)
    safe(function() knife:SetColor(Color(0, 0, 0, 0), 0, 99999, true, false) end)
end

function mod:StartKnifeDotVolley(player, claws, reach, origin)
    local now = (Game() and Game():GetFrameCount()) or 0
    table.insert(self.knifeDots, {
        player = player,
        claws = claws,
        reach = reach,
        pos = origin or player.Position,
        nextTick = now,
        untilFrame = now + 16,
    })
end

function mod:StartKnifeDot(player, dir, reach, tickMult, origin)
    local now = (Game() and Game():GetFrameCount()) or 0
    table.insert(self.knifeDots, {
        player = player,
        dir = dir,
        reach = reach,
        pos = origin or player.Position,
        tickMult = tickMult,
        nextTick = now,
        untilFrame = now + 16,
    })
end

function mod:OnFireKnife(knife)
    if self:EndingGuardActive() then return end
    if not knife then return end
    local spawner = safe(function() return knife.SpawnerEntity end)
    local player = spawner and safe(function() return spawner:ToPlayer() end)
    if not player or not self:IsZekrom(player) then return end
    if not self.momKnifeMode[cid(player)] then return end

    safe(function() knife:Remove() end)
end

function mod:FindFamiliarOwner(familiar)
    local owner = familiar and safe(function() return familiar.Player end)
    if owner and self:IsZekrom(owner) then return owner end
    -- Only the real owner matters: falling back to "the first Zekrom in the
    -- game" made other players' familiars shoot claws from the wrong position
    -- (multiplayer cross-talk) and deleted their native tears.
    return owner
end

function mod:UpdateFamiliarClaws()
    local game = Game()
    if not game then return end
    if (((game:GetFrameCount()) or 0) % 3) ~= 0 then return end
    for _, ent in ipairs(self:GetCachedRoomEntities()) do
        if ent and ent:Exists() and ent.Type == EntityType.ENTITY_TEAR then
            local spawner = safe(function() return ent.SpawnerEntity end)
            local familiar = spawner and safe(function() return spawner:ToFamiliar() end)
            if familiar then
                local variant = safe(function() return familiar.Variant end)
                if variant == FAMILIAR_INCUBUS or variant == FAMILIAR_TWISTED_PAIR
                    or variant == FAMILIAR_SMALL_BLOOD_CLOT
                    or variant == FAMILIAR_CAINS_EYE then
                    local owner = self:FindFamiliarOwner(familiar)
                    if owner and self:IsZekrom(owner)
                        and not self:HasClawOverride(owner) then
                        -- Native familiar tears are suppressed; the per-attack
                        -- FireFamiliarClaws path drives the copied claw instead.
                        safe(function() ent:Remove() end)
                    end
                end
            end
        end
    end
end

function mod:GetFamiliarClawScale(familiar)
    local variant = safe(function() return familiar.Variant end)
    if variant == FAMILIAR_INCUBUS then return 0.75 end
    if variant == FAMILIAR_TWISTED_PAIR then return 0.375 end
    if variant == FAMILIAR_CAINS_EYE then return 0.75 end
    if variant == FAMILIAR_SMALL_BLOOD_CLOT then
        local sub = safe(function() return familiar.SubType end) or 0
        if sub == 2 then return 0.43 end
        if sub == 3 then return 0.52 end
        return 0.35
    end
    return 0
end

function mod:ClawFromFamiliar(owner, familiar, tear, dirOverride)
    if not owner or not familiar then return end
    local key = cid(owner)
    local dir = dirOverride
    if not dir then
        local v = tear and safe(function() return tear.Velocity end)
        dir = v and v:Length() > 0.01 and v:Normalized()
            or DIRECTION_VECTOR[safe(function() return owner:GetFireDirection() end)] or Vector(0, 1)
    end
    local reach = self:GetReach(owner)
    local scale = self:GetFamiliarClawScale(familiar)
    local dmg = self:GetClawBaseDamage(owner) * scale
    self:SpawnSwing(owner, dir, reach, familiar.Position)
    self:MeleeHit(owner, dir, reach, dmg, familiar.Position)
end

function mod:OnFireTear(tear)
    if self:EndingGuardActive() then return end
    if not tear then return end
    local spawner = safe(function() return tear.SpawnerEntity end)
    local familiar = spawner and safe(function() return spawner:ToFamiliar() end)
    if familiar then
        local variant = safe(function() return familiar.Variant end)
        if variant == FAMILIAR_INCUBUS or variant == FAMILIAR_TWISTED_PAIR
                    or variant == FAMILIAR_SMALL_BLOOD_CLOT
                    or variant == FAMILIAR_CAINS_EYE then
            local owner = self:FindFamiliarOwner(familiar)
            if owner and self:IsZekrom(owner)
                and not self:HasClawOverride(owner) then
                safe(function() tear:Remove() end)
            end
        end
        return
    end
    local player = spawner and safe(function() return spawner:ToPlayer() end)
    if not player then
        -- A spawner that exists but is not a player (Sad Bombs' bomb, a wisp,
        -- an effect) means this tear did not come from the player's own tear
        -- stream. Parent usually still points back at the player for bomb-placed
        -- tears, so only fall back to Parent when there is no spawner at all --
        -- otherwise Sad Bombs' ring got deleted along with native tears.
        if spawner then return end
        local parent = safe(function() return tear.Parent end)
        player = parent and safe(function() return parent:ToPlayer() end)
    end
    if not player then return end
    local foundType = (BabySubType and BabySubType.BABY_FOUND_SOUL) or 59
    if safe(function() return player:GetPlayerType() end) == foundType then
        local game = Game()
        if game then
            for i = 0, game:GetNumPlayers() - 1 do
                local z = safe(function() return Isaac.GetPlayer(i) end)
                if z and self:IsZekrom(z)
                    and safe(function() return z:GetTrinketMultiplier(TRINKET_FOUND_SOUL) end) > 0 then
                    safe(function() tear:Remove() end)
                    return
                end
            end
        end
    end
    if not self:IsZekrom(player) then return end
    if tear.Variant == (TearVariant.FETUS or 50) then self:MouthShot(player) end
    -- It Hurts (c560) fires a ring of tears when the player is hit. Those are a
    -- real attack rather than the suppressed native tear stream, so let them
    -- through for a couple of frames after the hit.
    if safe(function() return player:HasCollectible(ID_IT_HURTS) end) == true then
        local untilFrame = self.itHurtsWindow[cid(player)]
        local frameNow = (Game() and Game():GetFrameCount()) or 0
        if untilFrame and frameNow <= untilFrame then return end
    end
    -- On-hit proc tears are the claw's own projectiles; never suppress them.
    if ONHIT_TEAR_VARIANTS[safe(function() return tear.Variant end)] then return end
    -- With native attack overrides, let the game's own projectiles through.
    if self:HasClawOverride(player) then return end
    -- Native tears are only visual; the claw attack itself is driven by
    -- UpdateNormalClaw so the attack multiplier is exact.
    safe(function() SFXManager():Stop(SoundEffect.SOUND_TEARS_FIRE) end)
    safe(function() tear:Remove() end)
end

function mod:DrawClaws(player, reflection)
    local claws = player:GetData().zkSwings
    if not claws or #claws == 0 then return end
    -- The body and the water copy share one sprite. The copy keeps the body's
    -- exact position, rotation and scale and only swaps in the watery tint, so
    -- it reads as the claw with a reflection filter rather than as a mirrored
    -- claw on the opposite side of the character.
    if not self:EnsureDrawSprite("clawBody", "gfx/effects/zekrom_flux.anm2") then return end
    local sprite = self.drawSprites.clawBody
    local now = Game():GetFrameCount()
    for i = #claws, 1, -1 do
        local claw = claws[i]
        local age = now - claw.startFrame
        if age < 0 or age >= claw.duration then
            if not reflection then table.remove(claws, i) end
        else
            -- Project both endpoints with the same camera. The sheet points up
            -- from the feet, with the outer edge 96 pixels from its pivot.
            local start = Isaac.WorldToScreen(claw.origin)
            local axis = Isaac.WorldToScreen(claw.tip) - start
            local size = axis:Length() / 96
            local base = axis:GetAngleDegrees() + 90
            sprite:SetFrame(claw.animation, age)
            sprite.Rotation = base
            sprite.Scale = Vector(size, size)
            sprite.Color = reflection and claw.reflection or claw.color
            sprite:Render(start, Vector.Zero, Vector.Zero)
        end
    end
end

function mod:OnEffectUpdate(eff)
    if not eff or not swingVariant or swingVariant <= 0 or eff.Variant ~= swingVariant then return end
    local spr = eff:GetSprite()
    if eff.FrameCount > 60 or spr:IsFinished(spr:GetAnimation()) then eff:Remove() end
end

-- ============================================================ Fusion Bolt
-- A target the bolt is allowed to touch at all: alive, a real enemy, and not
-- charmed/summoned. Friendly monsters take no damage from Zekrom's lightning,
-- so they are filtered out here as well as at the damage site.
function mod:IsHostileTarget(ent)
    if not ent or not ent:Exists() or ent:IsDead() then return false end
    if safe(function() return ent:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) end) == true then
        return false
    end
    return safe(function() return ent:IsActiveEnemy(false) end) == true
end

-- Target priority: the highest-HP target the claw could actually damage wins.
-- Damage-immune entities (Poky and friends) are only considered when nothing
-- hittable is left on screen, so a 100 HP Poky no longer steals every bolt
-- while normal enemies are standing around.
function mod:FindBoltTarget()
    local bestVuln, bestVulnHp = nil, -1
    local bestImmune, bestImmuneHp = nil, -1
    for _, ent in ipairs(safe(function() return Isaac.GetRoomEntities() end) or {}) do
        if self:IsHostileTarget(ent) then
            local hp = safe(function() return ent.HitPoints end) or 0
            if safe(function() return ent:IsVulnerableEnemy() end) == true then
                if hp > bestVulnHp then bestVuln, bestVulnHp = ent, hp end
            else
                if hp > bestImmuneHp then bestImmune, bestImmuneHp = ent, hp end
            end
        end
    end
    return bestVuln or bestImmune
end

function mod:UpdateBoltRoom(player)
    local key = cid(player)
    local idx = safe(function() return Game():GetLevel():GetCurrentRoomIndex() end) or 0
    if self.boltRoomIdx[key] ~= idx then
        self.boltRoomIdx[key] = idx
        self.boltFirstUsed[key] = nil
        self.boltLadderActive[key] = nil
    end
end

-- True when the player is invincible because of an item / trinket / card / pill,
-- not because of post-hit invulnerability frames.
-- Cached per logic frame: this is called up to three times per tick (shield
-- update, shield render, Neptunus gating) and each call costs ~8 pcall-wrapped
-- engine queries.
function mod:HasInvincibilitySource(player)
    local key = cid(player)
    local frame = (Game() and Game():GetFrameCount()) or 0
    local cached = self.invincibleCache[key]
    if cached and cached.frame == frame then return cached.value end
    local value = self:CheckInvincibilitySource(player)
    self.invincibleCache[key] = { frame = frame, value = value }
    return value
end

function mod:CheckInvincibilitySource(player)
    local effects = safe(function() return player:GetEffects() end)
    -- Mega Mush is invincible for the whole effect. That invincibility IS the
    -- giant form, so the shield bubble stays off until the effect ends. Every
    -- other source (Book of Shadows, Gamekid, Wafer, cards, ...) still draws.
    if effects and safe(function() return effects:HasCollectibleEffect(MEGA_MUSH_ID) end) == true then
        return false
    end
    if effects then
        for id in pairs(INVINCIBLE_COLLECTIBLES) do
            if safe(function() return effects:HasCollectibleEffect(id) end) == true then
                return true
            end
        end
        if safe(function() return effects:HasTrinketEffect(INVINCIBLE_TRINKET) end) == true then
            return true
        end
    end
    -- Cards and pills grant raw invincibility with no collectible effect. Hurt
    -- i-frames also report invincibility, so they have to be excluded or the
    -- shield would flash on every hit taken.
    if safe(function() return player:HasInvincibility() end) == true then
        local hurtFrames = safe(function() return player:GetDamageCooldown() end) or 0
        if hurtFrames <= 0 then return true end
    end
    return false
end

-- Shield rendering. The vanilla player anm2 has an empty "glow" layer (all 39
-- animations are self-closing <LayerAnimation/> stubs with no frames), so the
-- invincibility bubble cannot be lifted from the player sprite.
-- The Bishop Shield sheet is used instead: its centre is translucent and its
-- ring carries the energy, i.e. a bubble that encloses the body -- unlike the
-- Trinity Shield sheet, which is an opaque four-way spinning shield.
local SHIELD_ANM2 = "gfx/effects/zekrom_shield.anm2"
local SHIELD_ANIM = "Rotation"
local SHIELD_FRAMES = 7
local SHIELD_TICKS_PER_FRAME = 3
-- The player's Position is at the feet; lift the bubble so it encloses the body.
local SHIELD_Y_OFFSET = -16

function mod:EnsureShieldSprite(key)
    if self.shieldSprites[key] then return self.shieldSprites[key] end
    local spr = safe(function() return Sprite() end)
    if not spr then return nil end
    safe(function() spr:Load(SHIELD_ANM2, true) end)
    if safe(function() return spr:IsLoaded() end) ~= true then
        if not self.__shieldLoadWarned then
            self.__shieldLoadWarned = true
            safe(function()
                Isaac.DebugString("[Zekrom][SHIELD] failed to load " .. SHIELD_ANM2)
            end)
        end
        return nil
    end
    self.shieldSprites[key] = spr
    safe(function()
        Isaac.DebugString("[Zekrom][SHIELD] sprite loaded " .. SHIELD_ANM2)
    end)
    return spr
end

-- Draw the shield bubble. Called from the player render callback so it follows
-- the body exactly.
function mod:RenderShield(player)
    if not player or not self:IsZekrom(player) then return end
    if not self:HasInvincibilitySource(player) then return end
    local key = cid(player)
    local spr = self:EnsureShieldSprite(key)
    if not spr then return end
    local frame = (Game() and Game():GetFrameCount()) or 0
    local f = math.floor(frame / SHIELD_TICKS_PER_FRAME) % SHIELD_FRAMES
    safe(function() spr:SetFrame(SHIELD_ANIM, f) end)
    local sc = safe(function() return math.abs(player.SpriteScale.X) end) or 1.15
    if sc < 0.5 then sc = 0.5 elseif sc > 2.5 then sc = 2.5 end
    safe(function() spr.Scale = Vector(sc, sc) end)
    local pos = safe(function()
        return Isaac.WorldToScreen(player.Position + Vector(0, SHIELD_Y_OFFSET))
    end)
    if not pos then return end
    safe(function() spr:Render(pos, Vector.Zero, Vector.Zero) end)
end

function mod:UpdateInvincibleShield(player)
    -- Diagnostics only; the visual is drawn by RenderShield.
    local key = cid(player)
    local source = self:HasInvincibilitySource(player)
    if source ~= self.__shieldSourceSeen[key] then
        self.__shieldSourceSeen[key] = source
        safe(function()
            Isaac.DebugString("[Zekrom][SHIELD] source=" .. tostring(source)
                .. " inv=" .. tostring(safe(function() return player:HasInvincibility() end))
                .. " cd=" .. tostring(safe(function() return player:GetDamageCooldown() end))
                .. " has298=" .. tostring(safe(function()
                    return player:GetEffects():HasCollectibleEffect(298) end)))
        end)
    end
end

-- The link is cosmetic. VoltageDamage alone resolves each hop.
local ARC_HOP_DAMAGE_MULT = 0.5
local ARC_HOP_RANGE = 120
local ARC_MAX_HOPS = 4

function mod:ChainLightning(player, pos)
    if not player or not pos then return end
    if not self.boltLadderActive[cid(player)] then return end
    local arcDmg = (player.Damage or 3.5) * ARC_HOP_DAMAGE_MULT
    local hit = {}
    local from = pos
    local hops = 0
    while hops < ARC_MAX_HOPS do
        local best, bestDist = nil, ARC_HOP_RANGE
        for _, ent in ipairs(self:GetCachedRoomEntities()) do
            if ent and ent:Exists() and not ent:IsDead()
                and safe(function() return ent:IsActiveEnemy(false) end)
                and not safe(function() return ent:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) end) then
                local ptr = GetPtrHash(ent)
                if not hit[ptr] then
                    local d = (ent.Position - from):Length()
                    if d > 1 and d < bestDist then best, bestDist = ent, d end
                end
            end
        end
        if not best then break end
        hit[GetPtrHash(best)] = true
        hops = hops + 1
        self:SpawnArcVisual(player, from, best.Position)
        self:VoltageDamage(best, arcDmg, player)
        from = best.Position
    end
end

function mod:SpawnArcVisual(player, from, dest)
    local delta = dest - from
    local length = delta:Length()
    if length < 1 then return end
    local sx = length * fluxScale(from) / 96
    self:SpawnFlux(player, "Link", from + delta * .5, sx, math.min(1, sx * 2),
        delta:GetAngleDegrees(), .92)
end

function mod:UseFusionBolt(player)
    self:UpdateBoltRoom(player)
    local key = cid(player)
    if safe(function() return player:HasCollectible(ID_JACOBS_LADDER) end) then
        self:StartJacobWave(player)
        return
    end
    if not self.boltFirstUsed[key] then
        self.boltFirstUsed[key] = true
        -- Grant Jacob's Ladder-style chaining for this room and the ring.
        self.boltLadderActive[key] = true
        self:SpawnFlux(player, "Corona", player.Position, 140 * fluxScale(player.Position) / 87)
        local arcDmg = (player.Damage or 3.5) * ARC_HOP_DAMAGE_MULT
        local hitRing = {}
        for _, ent in ipairs(self:GetCachedRoomEntities()) do
            if ent and ent:Exists() and not ent:IsDead()
                and safe(function() return ent:IsActiveEnemy(false) end)
                and not safe(function() return ent:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) end) then
                local ptr = GetPtrHash(ent)
                if not hitRing[ptr] and (ent.Position - player.Position):Length() <= 140 then
                    hitRing[ptr] = true
                    self:VoltageDamage(ent, arcDmg, player)
                end
            end
        end
        self:Log("Fusion first use: Jacob's Ladder ring")
        return
    end
    self:CastFusionBolt(player)
end

-- Whole-room damage for the Jacob's Ladder field. Shared by the opening burst
-- and the repeating ticks so both use the same target filter.
-- Teravolt damage rule for every bolt path.
--   * hostile check first: friendly monsters never take Zekrom's damage
--   * normal target  -> ordinary TakeDamage
--   * immune target  -> try TakeDamage once; the engine buffers damage for the
--     NEXT frame, so the HP cannot be compared within the same tick. For a
--     target that is already known to be immune we therefore write the damage
--     straight into HitPoints, and kill it through the normal death path when
--     that would bring it to 0 or below.
function mod:VoltageDamage(ent, dmg, player)
    if not ent or not dmg or dmg <= 0 then return end
    if not self:IsHostileTarget(ent) then return end
    if safe(function() return ent:IsVulnerableEnemy() end) == true then
        safe(function() ent:TakeDamage(dmg, 0, EntityRef(player), 0) end)
        return
    end
    -- Immune target: still attempt the normal call first.
    safe(function() ent:TakeDamage(dmg, 0, EntityRef(player), 0) end)
    local hp = safe(function() return ent.HitPoints end) or 0
    if hp <= 0 then return end
    local newHp = hp - dmg
    if newHp <= 0 then
        -- Lethal: run the real death path so drops and kill attribution work.
        local ok = safe(function()
            ent:KillWithSource(EntityRef(player))
            return true
        end)
        if not ok then
            safe(function() ent:Kill() end)
        end
    else
        safe(function() ent.HitPoints = newHp end)
    end
end

function mod:JacobWaveHitRoom(player, dmg)
    if not player or not dmg or dmg <= 0 then return end
    for _, ent in ipairs(self:GetCachedRoomEntities()) do
        if ent and ent:Exists() and not ent:IsDead()
            and safe(function() return ent:IsActiveEnemy(false) end)
            and not safe(function() return ent:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) end) then
            self:VoltageDamage(ent, dmg, player)
        end
    end
end

function mod:StartJacobWave(player)
    if not player then return end
    local key = cid(player)
    local frame = (Game() and Game():GetFrameCount()) or 0
    if not self.jacobWaves then self.jacobWaves = {} end
    local atk = player.Damage or 3.5
    -- Opening burst: 3x ATK to the whole room immediately.
    self:JacobWaveHitRoom(player, atk * 3.0)
    self.jacobWaves[key] = {
        owner = player,
        damage = atk * 1.0,
        -- 1x ATK every half second for five seconds.
        nextTick = frame + 15,
        untilFrame = frame + 150,
    }
    self:SpawnFlux(player, "Wave", player.Position, 1.65)
    self:Log("Fusion Jacob wave: burst 3.0xATK, then 1.0xATK/0.5s for 5s")
end

function mod:UpdateJacobWaves()
    if not self.jacobWaves or next(self.jacobWaves) == nil then return end
    local frame = (Game() and Game():GetFrameCount()) or 0
    for key, wave in pairs(self.jacobWaves) do
        local owner = wave.owner
        if frame > wave.untilFrame or not owner or not owner:Exists()
            or safe(function() return owner:IsDead() end) then
            self.jacobWaves[key] = nil
        elseif frame >= wave.nextTick then
            wave.nextTick = frame + 15
            self:JacobWaveHitRoom(owner, wave.damage)
            -- Keep repeated pulses dim enough to read hostile projectiles.
            self:SpawnFlux(owner, "Wave", owner.Position, 1.12, nil, nil, .52)
        end
    end
end

function mod:CastFusionBolt(player)
    local room = safe(function() return Game():GetRoom() end)
    local target = self:FindBoltTarget()
    local pos
    if target then
        pos = target.Position
    elseif room then
        pos = safe(function() return room:GetCenterPos() end) or player.Position
    else
        pos = player.Position
    end

    local dmg = 8 * (player.Damage or 3.5)

    self:SpawnFlux(player, "Strike", pos, 95 * fluxScale(pos) / 57)

    for _, ent in ipairs(safe(function() return Isaac.GetRoomEntities() end) or {}) do
        if ent and ent:Exists() and not ent:IsDead() then
            local isEnemy = safe(function() return ent:IsActiveEnemy(false) end)
            local friendly = safe(function() return ent:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) end)
            if isEnemy and not friendly then
                if (ent.Position - pos):Length() <= 95 then
                    self:VoltageDamage(ent, dmg, player)
                    safe(function() ent:SetWeaknessCountdown(600) end)
                end
            end
        end
    end

    self:Log("Fusion Bolt dmg=" .. tostring(math.floor(dmg)) .. " at " .. tostring(pos.X) .. "," .. tostring(pos.Y))
end

function mod:OnUseCard(card, player)
    if not player or not self:IsZekrom(player) then return end
    if not Card or card ~= Card.CARD_REVERSE_HANGED_MAN then return end
    local frame = (Game() and Game():GetFrameCount()) or 0
    self.hangedBuffUntil[cid(player)] = frame + 30 * 60
    self:Log("Reverse Hanged Man buff 30s")
end

-- Tammy's Head normally fires a ring of tears. The claw replaces tears on
-- Zekrom, so it releases a ring of claw swipes instead. The vanilla tears are
-- still spawned by the game and removed by OnFireTear, so nothing has to be
-- suppressed here.
function mod:FireClawRing(player, count)
    if not player then return end
    count = count or 10
    if safe(function() return player:IsDead() end) then return end
    if self:IsFeared(player) then return end
    local reach = self:GetReach(player)
    local baseDmg = self:GetClawBaseDamage(player)
    self:PlayClawSound()
    local claws = {}
    for i = 1, count do
        local a = (i - 1) / count * math.pi * 2
        local d = Vector(math.cos(a), math.sin(a))
        -- Only the first swipe carries the Maw ring, same as a normal volley.
        self:DoSwing(player, d, nil, true, i > 1)
        claws[i] = {
            dir = d, reach = reach, damage = baseDmg,
            procs = self:RollClawProcs(player), spawned = {}, hit = false,
            hitTargets = self:HasAntiGravity(player) and {} or nil,
        }
    end
    self:MeleeHitVolley(player, claws)
    self:FinalizeVolleyDeadEye(player, claws)
    self:Log("Tammy's Head: claw ring count=" .. tostring(count))
end

function mod:OnUseItem(itemId, _, player)
    if self:EndingGuardActive() then return end
    if itemId == 127 then
        self.forceLevelResetAt = ((Game() and Game():GetFrameCount()) or 0) + 30
        self:Log("forget-me-now used: schedule reset")
    end
    if not player or not self:IsZekrom(player) then return nil end
    if itemId == 625 then
        player:GetData().zkMegaStart = Game():GetFrameCount()
    end
    -- Tammy's Head: release a ring of claws. The game still spawns its ring of
    -- tears; OnFireTear removes those, so only the claw ring is visible.
    if itemId == ID_TAMMYS_HEAD then
        self:FireClawRing(player, 10)
        return nil
    end
    if not boltId then self:ResolveTypes() end
    if not boltId or itemId ~= boltId then return nil end
    if getActiveItem(player, ActiveSlot.SLOT_POCKET) == boltId then player:GetData().zkVoltRemainder = nil end
    self:UseFusionBolt(player)

    -- Short casting animation (old mod: Head<dir>Charge for 10 frames).
    local now = (Game() and Game():GetFrameCount()) or 0
    local cidv = cid(player)
    local dir = safe(function() return player:GetFireDirection() end)
    local aim = self:GetShootVector(player)
    local name = (aim and dirName(aim)) or ({ [Direction.LEFT] = "Left", [Direction.UP] = "Up",
                    [Direction.RIGHT] = "Right", [Direction.DOWN] = "Down" })[dir] or "Down"
    self.attackAnim[cidv] = "Charge"
    self.attackStart[cidv] = now
    self.attackUntil[cidv] = now + 10
    self.attackLife[cidv] = 10
    self.attackDir[cidv] = name
    return true
end

-- ============================================================ pickups / charge
-- Other mods can register a custom variant/subtype or supply a per-pickup value.
mod.batteryValues = { [PICKUP_BATTERY] = { [1]=6, [2]=2, [3]=24, [4]=6 } }

function mod:RegisterBatteryValue(variant, subtype, points)
    assert(type(points) == "number" and points > 0 and points % 1 == 0)
    self.batteryValues[variant] = self.batteryValues[variant] or {}
    self.batteryValues[variant][subtype] = points
end

function mod:BatteryValue(pickup)
    local values = self.batteryValues[pickup.Variant]
    local registered = values and values[pickup.SubType]
    if registered then return registered end
    local data = pickup:GetData()
    local value = data.ZekromBatteryValue or data.BatteryChargeValue
    if pickup.Variant == PICKUP_BATTERY then
        value = value or data.ChargeValue or data.ChargeAmount or data.BatteryCharge
    end
    if not value and XMLData and (pickup.Variant == PICKUP_BATTERY or pickup.Variant >= 1000) then
        local cfg = safe(XMLData.GetEntityByTypeVarSub, EntityType.ENTITY_PICKUP,
            pickup.Variant, pickup.SubType, true)
        if cfg then
            value = cfg.zekrombatteryvalue or cfg.batterychargevalue
            if pickup.Variant == PICKUP_BATTERY then
                value = value or cfg.chargevalue or cfg.chargeamount or cfg.charge
            end
        end
    end
    value = tonumber(value)
    if value and value > 0 and value % 1 == 0 then return value end
end

-- A pickup registered through CustomHealthAPI (Fiend Folio and mods built on
-- it) is a battery when its definition says IsBattery. Such a definition only
-- carries CanCollect/OnCollect - no numeric charge value. While the main active
-- can still take charge the source mod's own collection handles the pickup
-- (its effect and its charge both apply natively). Once the main active is
-- full the source refuses to collect it, so Zekrom settles the pickup itself:
-- drain the active bar, let the source's OnCollect run once against the empty
-- bar, read back the charge the source granted, restore the bar and convert
-- that measured charge into Zekrom energy. The source's own effects (counters,
-- spawns, sounds) still run exactly once.
function mod:ChapiBatteryDef(pickup)
    local chapi = rawget(_G, "CustomHealthAPI")
    if type(chapi) ~= "table" then return nil end
    local lib = chapi.Library
    if type(lib) ~= "table" or type(lib.GetPickupDefinition) ~= "function" then return nil end
    local def = safe(lib.GetPickupDefinition, pickup.Variant, pickup.SubType)
    if type(def) ~= "table" or not def.IsBattery then return nil end
    return def
end

function mod:MeasureModBatteryCharge(player, pickup, def)
    if type(def.OnCollect) ~= "function" then return 0 end
    local slot = ActiveSlot and ActiveSlot.SLOT_PRIMARY or 0
    local before = self:GetActiveTotal(player, 0)
    safe(function() player:SetActiveCharge(0, slot) end)
    local drained = self:GetActiveTotal(player, 0)
    safe(function() def.OnCollect(player, pickup) end)
    local gained = self:GetActiveTotal(player, 0) - drained
    -- Put the bar back the way it was; only what the source granted converts.
    safe(function() player:SetActiveCharge(before, slot) end)
    if gained < 0 then gained = 0 end
    return gained
end

function mod:CollectModBattery(pickup, player, def)
    if self:CanActiveAcceptCharge(player) then return nil end
    local data = pickup:GetData()
    local sprite = pickup:GetSprite()
    if data.zkCollected or sprite:IsPlaying("Collect") or sprite:IsFinished("Collect") then return true end
    if pickup.Wait > 0 then return true end
    if pickup:IsShopItem() then
        local price = pickup.Price
        if price > 0 then
            if player:GetNumCoins() < price then return true end
            player:AddCoins(-price)
        elseif price ~= 0 and price ~= -1000 then
            return nil
        end
    end
    local gained = self:MeasureModBatteryCharge(player, pickup, def)
    data.zkCollected = Game():GetFrameCount()
    safe(function() pickup.Touched = true end)
    pickup.EntityCollisionClass = EntityCollisionClass.ENTCOLL_NONE
    pickup.Velocity = Vector.Zero
    pickup:PlayPickupSound()
    sprite:Play("Collect", true)
    if gained > 0 then self:AddEnergy(player, gained) end
    return true
end

-- Reconcile purchases after the engine has charged the active and handled Restock.
function mod:OnChargePurchase(pickup, player)
    local data = pickup:GetData()
    local pending = data.zkPurchase
    if not pending or pending.owner ~= GetPtrHash(player)
        or pending.frame ~= Game():GetFrameCount() then return end
    data.zkPurchase = nil
    local gained = math.max(0, self:GetActiveTotal(player, 0) - pending.before)
    self:AddChargeGain(player, pending.value, "purchase", gained)
end

function mod:CollectChargePickup(pickup, player, value, chargedKey)
    local data = pickup:GetData()
    local sprite = pickup:GetSprite()
    if data.zkCollected or sprite:IsPlaying("Collect") or sprite:IsFinished("Collect") then return true end
    if pickup.Wait > 0 then return true end
    if pickup:IsShopItem() then
        if chargedKey or self:CanActiveAcceptCharge(player) then
            data.zkPurchase = { owner = GetPtrHash(player), frame = Game():GetFrameCount(),
                before = self:GetActiveTotal(player, 0), value = value }
            return nil
        end
        local price = pickup.Price
        if price > 0 then
            if player:GetNumCoins() < price then return true end
            player:AddCoins(-price)
        elseif price ~= 0 and price ~= -1000 then
            return nil
        end
    end
    data.zkCollected = Game():GetFrameCount()
    pickup.EntityCollisionClass = EntityCollisionClass.ENTCOLL_NONE
    pickup.Velocity = Vector.Zero
    pickup:PlayPickupSound()
    sprite:Play("Collect", true)
    if chargedKey then player:AddKeys(1) end
    self:AddChargeGain(player, value, chargedKey and "chargedkey" or "battery")
    return true
end

function mod:OnPrePickupCollision(pickup, collider)
    if self:EndingGuardActive() then return nil end
    if not pickup or not collider then return nil end
    local player = safe(function() return collider:ToPlayer() end)
    if not player then return nil end
    -- Only the Zekrom character needs the ending guard. Setting it for any
    -- player froze this mod's callbacks on other characters too.
    if not self:IsZekrom(player) then return nil end
    -- End chest (5.340) / challenge trophy (5.370): stop mod before the
    -- ending/cutscene starts, instead of waiting for boss death.
    if pickup.Variant == 340 or pickup.Variant == 370 then
        local stage = safe(function() return Game():GetLevel():GetStage() end) or 0
        local hasPhoto = safe(function() return player:HasCollectible(327) end)
            or safe(function() return player:HasCollectible(328) end)
        local guard = false
        if pickup.Variant == 370 then
            -- Challenge trophy is always a real ending.
            guard = true
        elseif pickup.Variant == 340 then
            if stage == 10 and hasPhoto then
                -- Sheol/Cathedral + Polaroid/Negative -> Dark Room/Chest.
                guard = false
            elseif stage >= 10 and stage <= 11 then
                -- Stage 10 without photo or stage 11 chest -> ending CG.
                guard = true
            else
                -- A chest spawned outside the ending locations returns to the
                -- title screen and counts a win streak, but plays no CG.
                guard = false
            end
        end
        if guard then
            self.endingGuard = "chest"
            self:Log("ending chest/trophy: guard on stage=" .. tostring(stage))
        else
            self:Log("ending chest ignored stage=" .. tostring(stage)
                .. " photo=" .. tostring(hasPhoto))
        end
        return nil
    end
    local chargedKey = pickup.Variant == PickupVariant.PICKUP_KEY
        and pickup.SubType == (KeySubType.KEY_CHARGED or 4)
    local value = chargedKey and 6 or self:BatteryValue(pickup)
    local chapi = nil
    if not chargedKey and not value then chapi = self:ChapiBatteryDef(pickup) end
    if not chargedKey and (value or pickup.Variant == PICKUP_BATTERY or chapi)
        and not self:CanActiveAcceptCharge(player) and self:GetEnergy(player) >= self:GetEnergyCap(player) then
        if pickup:IsShopItem() then return true end
        -- Preserve native push physics, but skip collection.
        return false
    end
    -- Other mods' batteries: native collection while the active has room,
    -- Zekrom's conversion once it is full.
    if chapi then return self:CollectModBattery(pickup, player, chapi) end
    -- Unknown pickups retain their own mod's collection logic.
    if not value then return nil end
    return self:CollectChargePickup(pickup, player, value, chargedKey)
end

function mod:ConvertChargeOverflow(player)
    local slots = {
        ActiveSlot and ActiveSlot.SLOT_PRIMARY or 0,
        ActiveSlot and ActiveSlot.SLOT_POCKET or 2,
    }
    for _, slot in ipairs(slots) do
        local maxTotal = self:GetActiveTotalMax(player, slot)
        if maxTotal > 0 then
            local total = self:GetActiveTotal(player, slot)
            if total > maxTotal then
                local unit = self:GetChargeUnit(player, slot)
                local points = math.floor((total - maxTotal) / unit + 0.5)
                if points > 0 then self:AddEnergyRaw(player, points) end
                safe(function() player:SetActiveCharge(maxTotal, slot) end)
            end
        end
    end
end

-- ============================================================ kills (4.5 Volt / Jumper Cables)
function mod:OnEntityKill(ent)
    if not ent then return end
    if ent.Type == 951 and ent.Variant == 0 then
        local stage = safe(function() return Game():GetLevel():GetStage() end) or 0
        if stage == 13 then
            -- Wait for the actual cutscene instead of guarding during death anim.
            self.pendingNightmareEnding = true
            self:Log("Beast death stage13: waiting for cutscene")
        else
            self:Log("Beast death ignored stage=" .. tostring(stage))
        end
    end
    if self:EndingGuardActive() then return end
    local ptr = GetPtrHash(ent)
    local mark = self.clawKillMarks[ptr]
    if mark then
        self.clawKillMarks[ptr] = nil
        local frame = (Game() and Game():GetFrameCount()) or 0
        if (self.hangedBuffUntil[cid(mark.player)] or 0) > frame
            and frame - (mark.frame or 0) <= 4 then
            safe(function()
                Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COIN, 1,
                    ent.Position, Vector.Zero, mark.player)
            end)
        end
    end
    local isEnemy = safe(function() return ent:IsActiveEnemy(false) end)
    if not isEnemy then return end
    local game = Game()
    if not game then return end
    for i = 0, game:GetNumPlayers() - 1 do
        local player = safe(function() return Isaac.GetPlayer(i) end)
        if player and self:IsZekrom(player) then
            local key = cid(player)
            -- Jumper Cables only counts kills while held, and only calls the
            -- charge routine on every 15th kill. 4.5 Volt is damage-based and
            -- is handled entirely in OnEntityTakeDmg; it must not charge on kill.
            if safe(function() return player:HasCollectible(ID_CABLES) end) then
                self.killCount[key] = (self.killCount[key] or 0) + 1
                if self.killCount[key] % 15 == 0 then
                    local slot = ActiveSlot and ActiveSlot.SLOT_PRIMARY or 0
                    local add = self:HasBirthright(player) and 2 or 1
                    self:AddChargeToSlot(player, slot, add)
                    self:Log("Jumper Cables 15 kills: +" .. tostring(add) .. " charge")
                end
            end
        end
    end
end

-- ============================================================ per-frame upkeep
function mod:EnsureFlight(player)
    safe(function() player.CanFly = true end)
end

function mod:EnsureFusionBolt(player)
    if not self.boltInitialized then self.boltInitialized = {} end
    if not boltId then self:ResolveTypes() end
    if not boltId then return end

    local pocketSlot = ActiveSlot and ActiveSlot.SLOT_POCKET or 2
    local primarySlot = ActiveSlot and ActiveSlot.SLOT_PRIMARY or 0

    -- Fusion Bolt starts in the pocket/card active, as in the old mod.
    if getActiveItem(player, primarySlot) == boltId then
        safe(function() player:RemoveCollectible(boltId) end)
    end
    local added = false
    if getActiveItem(player, pocketSlot) ~= boltId then
        -- Put it into the pocket active/card slot directly. Never fall back to
        -- AddCollectible without a slot: that creates a temporary primary
        -- Fusion Bolt, which is exactly what we must avoid.
        safe(function() player:SetPocketActiveItem(boltId, pocketSlot, true) end)
        if getActiveItem(player, pocketSlot) ~= boltId then
            safe(function() player:AddCollectible(boltId, 2, false, pocketSlot) end)
        end
        added = true
    end
    if getActiveItem(player, primarySlot) == boltId then
        safe(function() player:RemoveCollectible(boltId) end)
    end
    local key = cid(player)
    if getActiveItem(player, pocketSlot) == boltId then
        -- Only initialize the charge when the item was just created (or on a
        -- brand-new run). Never overwrite an existing saved charge on restart
        -- or on every new floor; that was turning a 2x charge back into 1x.
        if added or (not self.continuedRun and not self.boltInitialized[key]) then
            local maxTotal = self:GetActiveTotalMax(player, pocketSlot)
            if not maxTotal or maxTotal <= 0 then maxTotal = 4 end
            safe(function() player:SetActiveCharge(maxTotal, pocketSlot) end)
        end
        self.boltInitialized[key] = true
    end
end

function mod:EnsureStartingItems(player)
    -- players.xml grants the bulb; this is a safety net for odd load orders.
    -- The Battery is no longer granted (2026-12-07 balance pass): a starting
    -- battery doubled the active charge bar, kept the energy cap at 10 and
    -- let the full-energy DPS plateau sit above Azazel's.
    if not safe(function() return player:HasTrinket(TRINKET_BULB) end) then
        safe(function() player:AddTrinket(TRINKET_BULB) end)
    end
end

function mod:EnsureBlackHearts(player)
    -- players.xml (REPENTOGON "blackhearts") normally does this. Only patch the
    -- completely empty fresh spawn so a continued/damaged run is never refilled.
    local black = safe(function() return player:GetBlackHearts() end) or 0
    local red = safe(function() return player:GetHearts() end) or 0
    local soul = safe(function() return player:GetSoulHearts() end) or 0
    local max = safe(function() return player:GetMaxHearts() end) or 0
    if black == 0 and red == 0 and soul == 0 and max == 0 then
        safe(function() player:AddBlackHearts(6) end)
    end
end

-- Base charge granted by a room clear, before 4.5 Volt suppression.
function mod:GetClearCharge(room)
    local rtype = safe(function() return room:GetType() end)
    -- Challenge rooms and Boss Rush are multi-wave rooms. Their energy is paid
    -- per wave inside UpdateRoomClear, so the final room-clear trigger must not
    -- pay again (it fires once, at the end, for the whole ambush).
    if RoomType and RoomType.ROOM_BOSSRUSH and rtype == RoomType.ROOM_BOSSRUSH then return 0 end
    if RoomType and RoomType.ROOM_CHALLENGE and rtype == RoomType.ROOM_CHALLENGE then return 0 end
    local shape = safe(function() return room:GetRoomShape() end)
    if shape and RoomShape then
        if (RoomShape.ROOMSHAPE_2x2 and shape == RoomShape.ROOMSHAPE_2x2)
            or (RoomShape.ROOMSHAPE_LTL and shape == RoomShape.ROOMSHAPE_LTL)
            or (RoomShape.ROOMSHAPE_LTR and shape == RoomShape.ROOMSHAPE_LTR)
            or (RoomShape.ROOMSHAPE_LBL and shape == RoomShape.ROOMSHAPE_LBL)
            or (RoomShape.ROOMSHAPE_LBR and shape == RoomShape.ROOMSHAPE_LBR) then
            return 2
        end
    end
    return 1
end

function mod:OnPreRoomTriggerClear()
    local game = Game()
    if not game then return end
    for i = 0, game:GetNumPlayers() - 1 do
        local player = safe(function() return Isaac.GetPlayer(i) end)
        if player and self:IsZekrom(player) then
            self.preClearCharge[cid(player)] = self:GetActiveTotal(player, 0)
        end
    end
end

function mod:OnPostRoomTriggerClear()
    if self:EndingGuardActive() then return end
    local game = Game()
    if not game then return end
    local room = safe(function() return game:GetRoom() end)
    if not room then return end
    local level = safe(function() return game:GetLevel() end)
    local idx = safe(function() return level:GetCurrentRoomIndex() end) or 0
    -- The mirror world (Dimension.MIRROR) reuses the room index of the normal
    -- floor, so a plain index key treats the mirror copy as already paid once
    -- the normal room was cleared. Include the dimension in the key.
    local dim = safe(function() return level:GetDimension() end) or 0
    local amount = self:GetClearCharge(room)
    if amount <= 0 then return end
    for i = 0, game:GetNumPlayers() - 1 do
        local player = safe(function() return Isaac.GetPlayer(i) end)
        if player and self:IsZekrom(player) then
            -- Per-player key: each Zekrom on the team gets the payout once.
            local clearKey = idx .. "@" .. tostring(dim) .. "@" .. cid(player)
            if not self.clearGranted[clearKey] then
                self.clearGranted[clearKey] = true
                local key = cid(player)
                local before = self.preClearCharge[key]
                if before == nil then before = self:GetActiveTotal(player, 0) end
                local current = self:GetActiveTotal(player, 0)
                local unit = self:GetChargeUnit(player, 0)
                local native = math.floor((current - before) / unit + 0.5)
                local desired = amount
                if self:HasBirthright(player) then desired = desired * 2 end
                local needed = math.max(0, desired - native)
                self:Log("room clear callback native=" .. tostring(native)
                    .. " desired=" .. tostring(desired) .. " needed=" .. tostring(needed))
                if needed > 0 then
                    local mainItem = self:GetMainActive(player)
                    if mainItem ~= boltId and (mainItem == 0
                        or self:IsMainActiveFull(player) or self:IsOneShotActive(player)) then
                        local cap = self:GetEnergyCap(player)
                        local cur = self.energy[key] or 0
                        local v = math.min(cap, cur + needed)
                        if v ~= cur then
                            self.energy[key] = v
                            self.pendingBulbRefresh[key] = true
                            self:Log("room clear energy +" .. tostring(v - cur)
                                .. " energy=" .. tostring(v))
                        end
                    else
                        self:GrantRoomClearCharge(player, needed, needed)
                    end
                end
            end
        end
    end
end

function mod:UpdateRoomClear()
    local game = Game()
    local room = game and safe(function() return game:GetRoom() end)
    if not room then return end
    local level = safe(function() return game:GetLevel() end)
    local idx = safe(function() return level:GetCurrentRoomIndex() end) or 0
    local clear = safe(function() return room:IsClear() end) or false

    if self.clearRoom ~= idx then
        self.clearRoom = idx
        self.clearWas = clear
        self.greedWave = safe(function() return level.GreedModeWave end)
        for i = 0, game:GetNumPlayers() - 1 do
            local player = safe(function() return Isaac.GetPlayer(i) end)
            if player and self:IsZekrom(player) then
                local roomKey = cid(player)
                self.ambushWave[roomKey] = 0
                self.ambushSeen[roomKey] = false
            end
        end
        return
    end

    self.clearWas = clear
    for i = 0, game:GetNumPlayers() - 1 do
        local player = safe(function() return Isaac.GetPlayer(i) end)
        if player and self:IsZekrom(player) then
            self:UpdateRoomClearForPlayer(player, room, level, game)
        end
    end
end

function mod:UpdateRoomClearForPlayer(player, room, level, game)
    local roomKey = cid(player)

    -- Greed waves: the wave counter ticks up as the spawn telegraph appears,
    -- which is exactly the "new wave showed up" moment. 4.5 Volt suppresses
    -- the payout, matching the room-clear path.
    if safe(function() return game:IsGreedMode() end) then
        local wave = safe(function() return level.GreedModeWave end)
        if wave and self.greedWave and wave > self.greedWave then
            if not safe(function() return player:HasCollectible(ID_VOLT) end)
                and self:CanAccumulateEnergy(player) then
                self:AddEnergyRaw(player, 1)
            end
        end
        return
    end

    -- Challenge rooms / Boss Rush: pay once per wave, after the wave actually
    -- spawned (alive > 0 seen) and was then wiped out. The room-clear callback
    -- is skipped for these types (GetClearCharge returns 0) so nothing is paid
    -- twice; it only fires once, at the very end of the whole ambush.
    local rtype = safe(function() return room:GetType() end)
    local isBossRush = RoomType and RoomType.ROOM_BOSSRUSH and rtype == RoomType.ROOM_BOSSRUSH
    local isChallenge = RoomType and RoomType.ROOM_CHALLENGE and rtype == RoomType.ROOM_CHALLENGE
    if not isBossRush and not isChallenge then return end

    local wave = safe(function() return Ambush.GetCurrentWave() end) or 0
    local alive = safe(function() return room:GetAliveEnemiesCount() end) or 0
    if wave > (self.ambushWave[roomKey] or 0) then
        self.ambushWave[roomKey] = wave
        self.ambushSeen[roomKey] = false
    end
    if alive > 0 then
        self.ambushSeen[roomKey] = true
    elseif self.ambushSeen[roomKey] then
        self.ambushSeen[roomKey] = false
        if not safe(function() return player:HasCollectible(ID_VOLT) end)
            and self:CanAccumulateEnergy(player) then
            self:AddEnergyRaw(player, isBossRush and 2 or 1)
        end
    end
end

function mod:OnPrePlayerAddHearts(player, amount, addHealthType, optionalArg)
    if not player or not self:IsZekrom(player) or not amount or amount <= 0 then return nil end
    local redType = (AddHealthType and AddHealthType.RED) or 1
    local maxType = (AddHealthType and AddHealthType.MAX) or 2
    if addHealthType == redType or addHealthType == maxType then
        -- Black-heart character: heart containers / red heart heal become black hearts.
        safe(function() player:AddBlackHearts(amount) end)
        return 0
    end
    return nil
end

-- Separate timed points from normal Volt bars. Never route them through energy.
function mod:ChargePocketFromDamage(player, damage)
    local slot = ActiveSlot and ActiveSlot.SLOT_POCKET or 2
    local data = player:GetData()
    if boltId <= 0 or getActiveItem(player, slot) ~= boltId then
        data.zkVoltRemainder = nil
        return
    end
    local current = player:GetActiveCharge(slot)
    if current >= 600 then data.zkVoltRemainder = nil; return end
    local total = (data.zkVoltRemainder or 0) + damage
    local points = math.floor(total / 2)
    local target = math.min(600, current + points)
    data.zkVoltRemainder = target < 600 and (total - points * 2) or nil
    if target > current then player:SetActiveCharge(target, slot) end
end

function mod:PreparePocketDamage(ent, src, amount, flags)
    ent:GetData().zkBoltHit = nil
    if not src or (flags & DamageFlag.DAMAGE_FAKE) ~= 0 then return end
    local owner = src
    for i=1,4 do
        if not owner then return end
        local player = owner:ToPlayer()
        if player then
            if not self:IsZekrom(player) or not player:HasCollectible(ID_VOLT) then return end
            local hp = ent.HitPoints
            if hp <= 0 then return end
            if ModCallbacks.MC_POST_ENTITY_TAKE_DMG then
                -- Wait for a confirmed hit so cancelled damage cannot charge the bolt.
                ent:GetData().zkBoltHit = {player=player, hp=hp, source=GetPtrHash(src)}
            else
                self:ChargePocketFromDamage(player, math.min(amount, hp))
            end
            return
        end
        owner = owner.SpawnerEntity or owner.Parent
    end
end

function mod:FinishPocketDamage(ent, amount, flags, source)
    local data = ent:GetData()
    local hit = data.zkBoltHit
    if not hit then return end
    data.zkBoltHit = nil
    if amount <= 0 or not source or not source.Entity or GetPtrHash(source.Entity) ~= hit.source then return end
    self:ChargePocketFromDamage(hit.player, math.min(amount, hit.hp))
end

function mod:OnEntityTakeDmg(ent, amount, flags, source, countdown)
    if self:EndingGuardActive() then return nil end
    if not ent or not amount or amount <= 0 then return nil end
    local victim = safe(function() return ent:ToPlayer() end)
    if victim and self:IsZekrom(victim)
        and safe(function() return victim:HasCollectible(156) end) then
        -- Nun's Habit: taking damage grants 1 charge; full active -> 1 energy.
        self:AddChargeToSlot(victim, 0, 1)
    end
    -- It Hurts (c560): remember the hit so its ring of tears is let through by
    -- OnFireTear. The window is deliberately tiny so ordinary attack tears are
    -- still suppressed.
    if victim and self:IsZekrom(victim)
        and safe(function() return victim:HasCollectible(ID_IT_HURTS) end) == true then
        local hurtFrame = (Game() and Game():GetFrameCount()) or 0
        self.itHurtsWindow[cid(victim)] = hurtFrame + 3
    end
    if not safe(function() return ent:IsActiveEnemy(false) end) then return nil end
    local src = safe(function() return source and source.Entity end)
    if not src then src = safe(function() return source and source:GetEntity() end) end
    self:PreparePocketDamage(ent, src, amount, flags)
    local player = src and safe(function() return src:ToPlayer() end)
    if not player or not self:IsZekrom(player) then return nil end
    if not safe(function() return player:HasCollectible(ID_VOLT) end) then return nil end

    local key = cid(player)
    -- 4.5 Volt only counts actual damage dealt. MC_ENTITY_TAKE_DMG gives the
    -- pre-damage amount, so clamp it to the enemy's current HP; otherwise high
    -- claw overkill would generate energy far too quickly.
    local hp = safe(function() return ent.HitPoints end) or amount
    if hp <= 0 then return nil end
    local actual = math.min(amount, hp)
    local dmg = (self.voltDamage[key] or 0) + actual
    local threshold = self.voltThreshold and self.voltThreshold[key]
    if not threshold then
        local stage = safe(function() return Game():GetLevel():GetStage() end) or 1
        threshold = 40 + 20 * math.max(1, stage)
        if not self.voltThreshold then self.voltThreshold = {} end
        self.voltThreshold[key] = threshold
    end
    while dmg >= threshold do
        self:AddChargeGain(player, 1, "volt")
        dmg = dmg - threshold
    end
    self.voltDamage[key] = dmg
    return nil
end

function mod:IsMirrorWorld()
    -- HasMirrorDimension() is true on the whole Downpour/Dross floor, including
    -- the normal area. Only invert when the player is actually in dimension 1
    -- (Dimension.MIRROR), otherwise normal Downpour attacks become reversed.
    local dim = safe(function() return Game():GetLevel():GetDimension() end)
    local has = safe(function() return Game():GetLevel():HasMirrorDimension() end)
    return has == true and dim == Dimension.MIRROR
end

function mod:IsFeared(player)
    return (safe(function() return player:GetFearCountdown() end) or 0) > 0
end

function mod:IsShootHeld(player)
    if not player then return false end
    if self:HasCrosshair(player) or safe(function() return player:HasCollectible(465) end) then
        return self:GetShootVector(player) ~= nil
    end
    local ci = safe(function() return player.ControllerIndex end) or 0
    local actions = {
        ButtonAction.ACTION_SHOOTLEFT,
        ButtonAction.ACTION_SHOOTRIGHT,
        ButtonAction.ACTION_SHOOTUP,
        ButtonAction.ACTION_SHOOTDOWN,
    }
    for _, action in ipairs(actions) do
        if safe(function() return Input.IsActionPressed(action, ci) end) then return true end
    end
    return false
end

function mod:GetShootVector(player)
    if safe(function() return player:HasCollectible(394) end) then
        return self:GetCrosshairDir(player)
    end
    if safe(function() return player:HasCollectible(465) end) then
        -- Read the stick before converting digital buttons to eight directions.
        -- Engine vectors are already in room space. Ignore resting stick drift.
        local raw=safe(function() return player:GetShootingInput() end)
        if raw and raw:Length()>.1 then return raw:Normalized() end
        if not raw then
            local aim=safe(function() return player:GetAimDirection() end)
            if aim and aim:Length()>.1 then return aim:Normalized() end
        end
    end
    local actionDirs = {
        { ButtonAction.ACTION_SHOOTLEFT, Vector(-1, 0) },
        { ButtonAction.ACTION_SHOOTRIGHT, Vector(1, 0) },
        { ButtonAction.ACTION_SHOOTUP, Vector(0, -1) },
        { ButtonAction.ACTION_SHOOTDOWN, Vector(0, 1) },
    }
    local controllerIndex = safe(function() return player.ControllerIndex end) or 0
    local dir = nil
    for _, entry in ipairs(actionDirs) do
        if safe(function() return Input.IsActionPressed(entry[1], controllerIndex) end) then
            dir = dir and (dir + entry[2]) or entry[2]
        end
    end
    if not dir then return nil end
    dir = dir:Normalized()
    if dir:Length() < 0.01 then return nil end
    -- Shoot buttons are screen-relative; swings, hit tests and body poses
    -- use the direction in room coordinates.
    if dir.X ~= 0 and Game():GetRoom():IsMirrorWorld() then
        dir = Vector(-dir.X, dir.Y)
    end
    -- Tractor Beam keeps its four-way aim, derived from the shoot buttons.
    if safe(function() return player:HasCollectible(397) end) == true then
        if math.abs(dir.X) >= math.abs(dir.Y) then
            return dir.X < 0 and DIRECTION_VECTOR[Direction.LEFT] or DIRECTION_VECTOR[Direction.RIGHT]
        end
        return dir.Y < 0 and DIRECTION_VECTOR[Direction.UP] or DIRECTION_VECTOR[Direction.DOWN]
    end
    return dir
end

function mod:FireFamiliarClaws(owner, dir, count, knifeMode, damageMult)
    if not owner or not dir then return end
    for _, ent in ipairs(self:GetCachedRoomEntities()) do
        if ent and ent:Exists() and ent.Type == EntityType.ENTITY_FAMILIAR then
            local fam = safe(function() return ent:ToFamiliar() end)
            if fam then
                local variant = safe(function() return fam.Variant end)
                if variant == FAMILIAR_INCUBUS or variant == FAMILIAR_TWISTED_PAIR
                    or variant == FAMILIAR_SMALL_BLOOD_CLOT then
                    local famOwner = self:FindFamiliarOwner(fam)
                    if famOwner and GetPtrHash(famOwner) == GetPtrHash(owner) then
                        local baseAngle = dir:GetAngleDegrees()
                        local scale = self:GetFamiliarClawScale(fam) * (damageMult or 1.0)
                        local reach = self:GetReach(owner)
                        local claws = {}
                        local visual = self:GetClawVisualSet(count)
                        for i = 1, count do
                            local offset = (i - 1 - (count - 1) / 2) * 18
                            local a = math.rad(baseAngle + offset)
                            local d = Vector(math.cos(a), math.sin(a))
                            if knifeMode then
                                if visual[i] then self:SpawnSwing(owner, d, reach, fam.Position) end
                                claws[i] = { dir = d, reach = reach,
                                    damage = self:GetClawBaseDamage(owner) * 0.5 * scale,
                                    procs = self:RollClawProcs(owner), spawned = {}, hit = false }
                            else
                                if visual[i] then self:SpawnSwing(owner, d, reach, fam.Position) end
                                claws[i] = { dir = d, reach = reach,
                                    damage = self:GetClawBaseDamage(owner) * scale,
                                    procs = self:RollClawProcs(owner), spawned = {}, hit = false }
                            end
                        end
                        if knifeMode then
                            self:StartKnifeDotVolley(owner, claws, reach, fam.Position)
                        else
                            self:MeleeHitVolley(owner, claws, fam.Position)
                            self:FinalizeVolleyDeadEye(owner, claws)
                        end
                    end
                elseif variant == FAMILIAR_CAINS_EYE then
                    local famOwner = self:FindFamiliarOwner(fam)
                    if famOwner and GetPtrHash(famOwner) == GetPtrHash(owner) then
                        local dirs = { Vector(1, 0), Vector(-1, 0), Vector(0, 1), Vector(0, -1) }
                        local d = dirs[math.random(1, 4)]
                        local reach = self:GetReach(owner)
                        local claws = { {
                            dir = d, reach = reach,
                            damage = self:GetClawBaseDamage(owner) * 0.75 * (damageMult or 1.0),
                            procs = self:RollClawProcs(owner), spawned = {}, hit = false,
                        } }
                        self:SpawnSwing(owner, d, reach, fam.Position)
                        if knifeMode then
                            self:StartKnifeDotVolley(owner, claws, reach, fam.Position)
                        else
                            self:MeleeHitVolley(owner, claws, fam.Position)
                            self:FinalizeVolleyDeadEye(owner, claws)
                        end
                    end
                end
            end
        end
    end
end

function mod:GetClawVisualSet(count)
    local set = {}
    if count <= 4 then
        for i = 1, count do set[i] = true end
        return set
    end
    -- Four evenly spaced samples across the full fan, including both edges.
    for k = 1, 4 do
        local idx = math.floor((k - 1) * (count - 1) / 3 + 0.5) + 1
        set[idx] = true
    end
    return set
end

function mod:FinalizeVolleyDeadEye(player, claws)
    if not safe(function() return player:HasCollectible(373) end) then return end
    for _, c in ipairs(claws) do
        if c.hit then
            safe(function() player:AddDeadEyeCharge() end)
        else
            safe(function() player:ClearDeadEyeCharge(true) end)
        end
    end
end

function mod:FireSpiritSwordBeam(player, dir)
    if not safe(function() return player:HasCollectible(ID_SPIRIT_SWORD) end) then return end
    local hearts = (safe(function() return player:GetHearts() end) or 0)
        + (safe(function() return player:GetSoulHearts() end) or 0)
        + (safe(function() return player:GetBlackHearts() end) or 0)
    local containers = safe(function() return player:GetMaxHearts() end) or 0
    if hearts < containers then return end
    local tearEnt = safe(function()
        return Isaac.Spawn(EntityType.ENTITY_TEAR, TearVariant.SWORD_BEAM, 0,
            player.Position + dir * 20, dir * 10, player)
    end)
    local tear = tearEnt and safe(function() return tearEnt:ToTear() end)
    if not tear then return end
    safe(function() tear.CollisionDamage = 2 + (player.Damage or 3.5) end)
    safe(function() tear.TearFlags = player.TearFlags end)
    safe(function() tear.Velocity = dir * 10 end)
end

function mod:FireLeadPencilBurst(player, dir)
    if not player or not dir then return end
    local baseAngle = dir:GetAngleDegrees()
    for i = 1, 12 do
        local offset = (i - 1 - 11 / 2) * 4
        local a = math.rad(baseAngle + offset)
        local v = Vector(math.cos(a), math.sin(a))
        local ent = safe(function()
            return Isaac.Spawn(EntityType.ENTITY_TEAR, TearVariant.BLUE, 0,
                player.Position + dir * 20, v * 10, player)
        end)
        local tear = ent and safe(function() return ent:ToTear() end)
        if tear then
            safe(function() tear.CollisionDamage = (player.Damage or 3.5) end)
            safe(function() tear.TearFlags = player.TearFlags end)
        end
    end
    self:Log("Lead Pencil burst: 12 tears")
end

function mod:AddLeadPencilAttacks(player, count, dir)
    if not player or not count or count <= 0 then return end
    if not safe(function() return player:HasCollectible(ID_LEAD_PENCIL) end) then return end
    local key = cid(player)
    self.leadPencilCount[key] = (self.leadPencilCount[key] or 0) + count
    while self.leadPencilCount[key] >= 15 do
        self.leadPencilCount[key] = self.leadPencilCount[key] - 15
        self:FireLeadPencilBurst(player, dir)
    end
end

function mod:TryLokiHorns(player, dir)
    if not player or not dir then return end
    if not safe(function() return player:HasCollectible(ID_LOKI_HORNS) end) then return end
    local luck = safe(function() return player.Luck end) or 0
    local chance = math.min(1.0, math.max(0.0, (5 * luck + 25) / 100))
    if math.random() >= chance then return end

    local ax, ay = math.abs(dir.X), math.abs(dir.Y)
    local skip
    if ax >= ay then
        skip = dir.X >= 0 and Vector(1, 0) or Vector(-1, 0)
    else
        skip = dir.Y >= 0 and Vector(0, 1) or Vector(0, -1)
    end
    local dirs = { Vector(1, 0), Vector(-1, 0), Vector(0, 1), Vector(0, -1) }
    local fired = 0
    for _, d in ipairs(dirs) do
        if d.X ~= skip.X or d.Y ~= skip.Y then
            self:DoSwing(player, d)
            fired = fired + 1
        end
    end
    self:Log("Loki's Horns proc: " .. tostring(fired) .. " extra claws")
end

function mod:PlayClawSound()
    if not self.clawSoundId or self.clawSoundId <= 0 then
        -- Unique file name avoids colliding with vanilla/other mod sound IDs.
        local id = safe(function() return Isaac.GetSoundIdByName("zekrom decapattack") end)
        if id and id > 0 then
            self.clawSoundId = id
            self:Log("claw sound id=" .. tostring(id))
        end
    end
    if self.clawSoundId and self.clawSoundId > 0 then
        safe(function() SFXManager():Play(self.clawSoundId, 1, 0, false, 1) end)
    end
end

function mod:GetChocolateT(player)
    local mfd = safe(function() return player.MaxFireDelay end) or 10
    return 30.0 / (mfd + 1)
end

function mod:GetChocolateChargeMultiplier(player, heldFrames)
    if not safe(function() return player:HasCollectible(69) end) then return 1.0 end
    local t = self:GetChocolateT(player)
    local maxN = math.max(1, math.floor(75.0 / t))
    local n = math.min(maxN, math.max(0, math.floor(heldFrames / 2)))
    return math.max(1.0, n * t / 75.0 * 4.0)
end

function mod:UpdateCurseEye(player)
    if not safe(function() return player:HasCollectible(ID_CURSE_EYE) end) then
        local key = cid(player)
        self.curseEye[key] = nil
        self.curseEyeQueue[key] = nil
        return false
    end
    if self:HasClawOverride(player) then
        local key = cid(player)
        self.curseEye[key] = nil
        self.curseEyeQueue[key] = nil
        return false
    end
    if self:HasMilkFire(player) then
        local key = cid(player)
        self.curseEye[key] = nil
        self.curseEyeQueue[key] = nil
        return false
    end

    if not self.curseEyeLastDir then self.curseEyeLastDir = {} end
    local key = cid(player)
    local frame = (Game() and Game():GetFrameCount()) or 0
    local knifeMode = self.momKnifeMode[key] == true
    if safe(function() return player:IsDead() end) or self:IsFeared(player) then
        self.curseEye[key] = nil
        self.curseEyeQueue[key] = nil
        return true
    end

    local queue = self.curseEyeQueue[key]
    if queue then
        if frame >= queue.nextFrame then
            if queue.remaining > 0 then
                self:PerformChargedClaw(player, queue.dir, queue.mult or 1.0, queue.knife)
                queue.remaining = queue.remaining - 1
                queue.nextFrame = frame + (queue.interval or 6)
            end
        end
        if queue.remaining <= 0 then self.curseEyeQueue[key] = nil end
        return true
    end

    if safe(function() return player:IsDead() end) or self:IsFeared(player) then
        self.curseEye[key] = nil
        return true
    end

    local crossDir = self:GetCrosshairDir(player)
    local crosshair = crossDir ~= nil
    local held = self:IsShootHeld(player) or crosshair
    local heldDir = crossDir or self:GetShootVector(player)
    if heldDir then self.curseEyeLastDir[key] = heldDir end
    local dir = heldDir or self.curseEyeLastDir[key]
        or DIRECTION_VECTOR[safe(function() return player:GetFireDirection() end)] or Vector(0, 1)
    local t = self:GetChocolateT(player)

    if t >= 30 then
        -- No charging: while held, start a 5-hit burst every 0.2s.
        local state = self.curseEye[key]
        if held then
            if not state then
                self.curseEye[key] = { nextBurst = frame, dir = dir }
                state = self.curseEye[key]
            end
            if heldDir then state.dir = heldDir end
            if frame >= (state.nextBurst or 0) then
                local mult = 1.0
                if safe(function() return player:HasCollectible(69) end) then
                    mult = t / 75.0 * 4.0
                end
                self.curseEyeQueue[key] = {
                    remaining = 5, nextFrame = frame, dir = state.dir,
                    knife = knifeMode, mult = mult, interval = 2,
                }
                state.nextBurst = frame + 12
            end
        else
            self.curseEye[key] = nil
        end
        return true
    end

    local maxFrames = math.max(1, math.floor((2.0 / t) * 60))
    local state = self.curseEye[key]
    if held then
        if not state then
            state = { start = frame, dir = dir }
            self.curseEye[key] = state
        elseif heldDir then
            state.dir = heldDir
        end
        local charged = state and (frame - state.start) or 0
        if not (crosshair and charged >= maxFrames) then
            return true
        end
    end

    if state then
        local charged = math.min(maxFrames, math.max(0, frame - state.start))
        local fraction = math.max(0, math.min(1, charged / maxFrames))
        local attacks = 1 + math.floor(fraction * 4 + 0.00001)
        local mult = self:GetChocolateChargeMultiplier(player, charged)
        self.curseEye[key] = nil
        self.curseEyeQueue[key] = {
            remaining = attacks,
            nextFrame = frame,
            dir = state.dir,
            knife = knifeMode,
            mult = mult,
            interval = 2,
        }
        self:Log("Curse Eye release attacks=" .. tostring(attacks)
            .. " mult=" .. tostring(mult))
    end
    return true
end

function mod:PerformChargedClaw(player, dir, mult, knifeMode)
    if not dir or not mult or mult <= 0 then return end
    if knifeMode then
        self:UpdateMomKnifeClaw(player, dir, mult)
    else
        self:UpdateNormalClaw(player, dir, mult)
    end
end

function mod:UpdateChocolateMilk(player)
    if not self.chocLastDir then self.chocLastDir = {} end
    if self:HasClawOverride(player) then
        self.choc[cid(player)] = nil
        return false
    end
    if self:HasMilkFire(player) then
        self.choc[cid(player)] = nil
        return false
    end
    if not safe(function() return player:HasCollectible(69) end) then
        self.choc[cid(player)] = nil
        return false
    end
    local key = cid(player)
    local frame = (Game() and Game():GetFrameCount()) or 0
    local crossDir = self:GetCrosshairDir(player)
    local crosshair = crossDir ~= nil
    local shootHeld = self:IsShootHeld(player) or crosshair
    local heldDir = crossDir or self:GetShootVector(player)
    if heldDir then self.chocLastDir[key] = heldDir end
    local knifeMode = self.momKnifeMode[key] == true
    local t = self:GetChocolateT(player)

    if safe(function() return player:IsDead() end) or self:IsFeared(player) then
        self.choc[key] = nil
        return true
    end

    if t >= 30 then
        -- Very high fire rate: no charge, 30 attacks per second while held.
        local dir = heldDir or self.chocLastDir[key]
            or DIRECTION_VECTOR[safe(function() return player:GetFireDirection() end)] or Vector(0, 1)
        if shootHeld and frame >= (self.clawNextFire[key] or 0) then
            local mult = t / 75.0 * 4.0
            self:PerformChargedClaw(player, dir, mult, knifeMode)
            self.clawNextFire[key] = frame + 2
        end
        return true
    end

    local maxN = math.max(1, math.floor(75.0 / t))
    local state = self.choc[key]
    if shootHeld then
        local dir = heldDir or self.chocLastDir[key]
            or DIRECTION_VECTOR[safe(function() return player:GetFireDirection() end)] or Vector(0, 1)
        if not state then
            state = { start = frame, dir = dir }
            self.choc[key] = state
        elseif heldDir then
            state.dir = heldDir
        end
        local n = state and math.min(maxN, math.floor((frame - state.start) / 2)) or 0
        if not (crosshair and n >= maxN) then
            return true
        end
    end

    if state then
        local n = math.min(maxN, math.floor((frame - state.start) / 2))
        if n >= 2 then
            self:PerformChargedClaw(player, state.dir, n * t / 75.0 * 4.0, knifeMode)
        end
        self.choc[key] = nil
    end
    return true
end

function mod:FireGreedCoinTear(player, dir)
    if not player or not dir then return end
    local hasCoin = (safe(function() return player.Coins end) or 0) > 0
    local dmg = hasCoin and ((player.Damage or 3.5) * 1.5 + 10) or (player.Damage or 3.5)
    if hasCoin then safe(function() player:AddCoins(-1) end) end
    local tear = safe(function()
        local e = Isaac.Spawn(EntityType.ENTITY_TEAR, TearVariant.BLUE, 0,
            player.Position + dir * 20, dir * 10, player)
        return e and e:ToTear()
    end)
    if tear then
        safe(function() tear.CollisionDamage = dmg end)
        safe(function() tear.TearFlags = player.TearFlags end)
        safe(function() tear:AddTearFlags(TearFlags.TEAR_GREED_COIN) end)
    end
    self:Log("Eye of Greed coin tear dmg=" .. tostring(math.floor(dmg)))
end

function mod:AddGreedEyeAttack(player, dir)
    if not player or not dir then return end
    if not safe(function() return player:HasCollectible(ID_EYE_GREED) end) then return end
    local key = cid(player)
    self.greedEyeCount[key] = (self.greedEyeCount[key] or 0) + 1
    if self.greedEyeCount[key] >= 20 then
        self.greedEyeCount[key] = self.greedEyeCount[key] - 20
        self:FireGreedCoinTear(player, dir)
    end
end

function mod:MaybeDropKeeperCoin(player, pos)
    if not player or not pos then return end
    if not safe(function() return player:HasCollectible(ID_HEAD_KEEPER) end) then return end
    if math.random() >= 0.05 then return end
    safe(function()
        Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COIN, 1,
            pos, Vector.Zero, player)
    end)
end

function mod:TryMomsEye(player, dir)
    if not player or not dir then return end
    if not safe(function() return player:HasCollectible(ID_MOMS_EYE) end) then return end
    local luck = safe(function() return player.Luck end) or 0
    local chance = math.min(1.0, math.max(0.0, (luck * 10 + 50) / 100))
    if math.random() >= chance then return end
    self:DoSwing(player, Vector(-dir.X, -dir.Y))
    self:Log("Mom's Eye proc: backward claw")
end

function mod:TryEyeTumor(player)
    if not player then return end
    if not safe(function() return player:HasCollectible(ID_EYE_TUMOR) end) then return end
    local n = math.random(0, 3)
    for i = 1, n do
        local a = math.random() * math.pi * 2
        self:DoSwing(player, Vector(math.cos(a), math.sin(a)))
    end
    if n > 0 then self:Log("Eye Tumor proc: " .. tostring(n) .. " extra claws") end
end

function mod:FireFoundSoulClaws(owner, dir, count, knifeMode, damageMult)
    if not owner or not dir or not count then return end
    local trinkets = safe(function() return owner:GetTrinketMultiplier(TRINKET_FOUND_SOUL) end) or 0
    if trinkets <= 0 and safe(function() return owner:HasTrinket(TRINKET_FOUND_SOUL) end) then
        trinkets = 1
    end
    if trinkets <= 0 then return end
    local scale = 0.5
    if trinkets >= 3 then scale = 1.0 elseif trinkets == 2 then scale = 0.75 end
    scale = scale * (damageMult or 1.0)
    local foundType = (BabySubType and BabySubType.BABY_FOUND_SOUL) or 59
    local game = Game()
    local total = game and game:GetNumPlayers() or 1
    for i = 0, total - 1 do
        local soul = safe(function() return Isaac.GetPlayer(i) end)
        if soul and soul ~= owner and safe(function() return soul:GetPlayerType() end) == foundType then
            local reach = self:GetReach(owner)
            local claws = {}
            for k = 1, count do
                local offset = (k - 1 - (count - 1) / 2) * 18
                local a = math.rad(dir:GetAngleDegrees() + offset)
                local d = Vector(math.cos(a), math.sin(a))
                self:SpawnSwing(owner, d, reach, soul.Position)
                claws[k] = { dir = d, reach = reach,
                    damage = self:GetClawBaseDamage(owner) * scale,
                    procs = self:RollClawProcs(owner), spawned = {}, hit = false }
            end
            if knifeMode then
                self:StartKnifeDotVolley(owner, claws, reach, soul.Position)
            else
                self:MeleeHitVolley(owner, claws, soul.Position)
                self:FinalizeVolleyDeadEye(owner, claws)
            end
        end
    end
end

function mod:SpawnC531Tear(player, dir)
    if not player or not dir then return end
    local variant = (TearVariant and TearVariant.BALLOON) or 35
    local speed = safe(function() return player.ShotSpeed end) or 1.0
    if speed <= 0 then speed = 1.0 end
    local pos = player.Position + dir * 12
    local tear = safe(function()
        return Isaac.Spawn(EntityType.ENTITY_TEAR, variant, 0, pos,
            dir * (speed * 10.0), player)
    end)
    if not tear then return end
    local t = safe(function() return tear:ToTear() end)
    if not t then return end
    -- No claw/attack multiplier: use the player's base tear damage.
    safe(function() t.CollisionDamage = player.Damage end)
    safe(function() t.TearFlags = player.TearFlags end)
    safe(function() t.Scale = 1.0 end)
    safe(function() t.Height = -20 end)
    safe(function() t.FallingAcceleration = 1.0 end)
    safe(function() t.FallingSpeed = -1.0 end)
end

function mod:HasAntiGravity(player)
    return player and safe(function() return player:HasCollectible(222) end) == true
end

-- Attack modes that replace the claw's firing: Neptunus does nothing here.
function mod:HasNeptuneOverride(player)
    if not player then return true end
    if self:HasClawOverride(player) then return true end
    for _, id in ipairs(NEPTUNE_OVERRIDE_IDS) do
        if safe(function() return player:HasCollectible(id) end) == true then
            return true
        end
    end
    return false
end

-- True while the claw is actively attacking this frame. The crosshair fires on
-- its own, so it counts as attacking even without holding the button.
function mod:IsClawAttacking(player)
    if not player or self:HoldBlocksClaw(player) then return false end
    if self:IsShootHeld(player) then return true end
    return self:HasCrosshair(player) and self:GetCrosshairDir(player) ~= nil
end

-- Fills / drains the Neptunus charge bar. Called once per player per update.
-- The vanilla item keeps its own charge bar running; this mirror only exists so
-- the claw can read it, since the claw is not a tear and the engine's fire-rate
-- bonus never reaches it.
-- True only for the invincibility states that forbid attacking (Unicorn Stump,
-- GameKid, ...). Book of Shadows' shield is explicitly NOT one of them: it lets
-- the player keep attacking, so Neptunus must keep working there.
function mod:IsNoAttackInvincibility(player)
    local effects = safe(function() return player:GetEffects() end)
    if not effects then return false end
    if safe(function() return effects:HasCollectibleEffect(SHIELD_EFFECT_ID) end) == true then
        return false
    end
    return self:HasInvincibilitySource(player)
end

function mod:UpdateNeptune(player)
    if not player or not self:IsZekrom(player) then return end
    local key = cid(player)
    if safe(function() return player:HasCollectible(ID_NEPTUNUS) end) ~= true
        or self:HasNeptuneOverride(player) then
        self.neptuneCharge[key] = nil
        return
    end
    -- While a cannot-attack invincibility is up the bar is left untouched, so it
    -- stays exactly where it was instead of draining on attacks that do not get
    -- the Neptunus rate boost anyway.
    if self:IsNoAttackInvincibility(player) then return end
    local charge = self.neptuneCharge[key] or 0
    if self:IsClawAttacking(player) then
        -- Attacking always drains, even at 0, so holding the button can never
        -- refill the bar.
        charge = math.max(0, charge - NEPTUNE_DRAIN)
    else
        charge = math.min(NEPTUNE_MAX, charge + NEPTUNE_GAIN)
    end
    self.neptuneCharge[key] = charge
end

-- Attack delay for the claw, shortened while Neptunus has charge left. The boost
-- is skipped during cannot-attack invincibility (plain fire rate there) but
-- still applies under a Book of Shadows shield.
function mod:GetClawAttackDelay(player)
    local key = cid(player)
    local delay = math.max(1, math.floor(player.MaxFireDelay or 10))
    if self:IsNoAttackInvincibility(player) then return delay end
    local charge = self.neptuneCharge[key] or 0
    if charge > 0 then
        delay = math.max(1, math.floor(delay / NEPTUNE_FIRE_DIVISOR))
    end
    return delay
end

function mod:HasCrosshair(player)
    return player and safe(function() return player:HasCollectible(394) end) == true
end

function mod:GetCrosshairDir(player)
    if not self:HasCrosshair(player) then return nil end

    -- Use the actual marker position, including when the stick is at rest.
    -- Never borrow another player's marker in co-op.
    local targetVariant = (EffectVariant and EffectVariant.TARGET) or 30
    local orphan, count = nil, 0
    for _, ent in ipairs(self:GetCachedRoomEntities()) do
        if ent and ent:Exists() and ent.Type == EntityType.ENTITY_EFFECT and ent.Variant == targetVariant then
            local owner=ent.Parent or ent.SpawnerEntity
            local delta=ent.Position-player.Position
            if owner and GetPtrHash(owner)==GetPtrHash(player) then
                return delta:Length()>=.01 and delta:Normalized() or nil
            elseif not owner then
                orphan,count=delta,count+1
            end
        end
    end
    if count==1 and orphan:Length()>=.01 and Game():GetNumPlayers()==1 then return orphan:Normalized() end
    -- Some target effects have no owner link. The native aim belongs to this
    -- player, unlike an arbitrary room target. Require active firing.
    local firing=safe(function() return player:GetFireDirection() end)
    if firing and firing~=Direction.NO_DIRECTION then
        local aim=safe(function() return player:GetAimDirection() end)
        if aim and aim:Length()>.01 then return aim:Normalized() end
    end
end

function mod:UpdateNormalClaw(player, forcedDir, forcedMult)
    if self:HoldBlocksClaw(player) then return end
    local key = cid(player)
    if self:HasClawOverride(player) then return end
    if self.momKnifeMode[key] then return end
    if safe(function() return player:IsDead() end) then return end
    if self:IsFeared(player) then return end
    local dir = forcedDir or self:GetShootVector(player)
    if not dir then return end

    local frame = (Game() and Game():GetFrameCount()) or 0
    if not forcedMult and frame < (self.clawNextFire[key] or 0) then return end
    local damageMult = forcedMult or 1.0
    self:PlayClawSound()

    local count = self:GetClawAttackCount(player)
    -- Tractor Beam converts multi-shot into a damage multiplier; without it
    -- the claw keeps spawning one claw per shot.
    if safe(function() return player:HasCollectible(397) end) == true then
        if count > 1 then damageMult = damageMult * count end
        count = 1
    end
    self:AddLeadPencilAttacks(player, 1, dir)
    self:AddGreedEyeAttack(player, dir)
    local baseAngle = dir:GetAngleDegrees()
    local reach = self:GetReach(player)
    local baseDmg = self:GetClawBaseDamage(player) * damageMult
    local claws = {}
    local visual = self:GetClawVisualSet(count)
    local firstVisual = true
    for i = 1, count do
        local offset = (i - 1 - (count - 1) / 2) * 18
        local a = math.rad(baseAngle + offset)
        local d = Vector(math.cos(a), math.sin(a))
        if visual[i] then
            self:DoSwing(player, d, nil, true, not firstVisual)
            firstVisual = false
        end
        claws[i] = { dir = d, reach = reach, damage = baseDmg,
            procs = self:RollClawProcs(player), spawned = {}, hit = false,
            hitTargets = self:HasAntiGravity(player) and {} or nil }
    end
    self:MeleeHitVolley(player, claws)
    self:FinalizeVolleyDeadEye(player, claws)
    if safe(function() return player:HasCollectible(531) end) == true
        and not self:HasC531Override(player) then
        local ck = cid(player)
        self.c531Shots[ck] = (self.c531Shots[ck] or 0) + 1
        if self.c531Shots[ck] % 3 == 0 then
            self:SpawnC531Tear(player, dir)
        end
    end

    if self:HasAntiGravity(player) then
        if not self.lingeringClaws then self.lingeringClaws = {} end
        local untilFrame = frame + 54
        for _, c in ipairs(claws) do
            self.lingeringClaws[#self.lingeringClaws + 1] = {
                owner = player, claw = c, clawTbl = { c },
                origin = player.Position, untilFrame = untilFrame }
        end
    end
    self:FireSpiritSwordBeam(player, dir)
    self:FireFamiliarClaws(player, dir, count, false, damageMult)
    local bookworm = safe(function() return player:HasPlayerForm(PlayerForm.PLAYERFORM_BOOK_WORM) end)
    if bookworm and math.random() < 0.25 then
        self:DoSwing(player, dir)
    end
    self:TryLokiHorns(player, dir)
    self:TryMomsEye(player, dir)
    self:TryEyeTumor(player)
    self:FireFoundSoulClaws(player, dir, count, false, damageMult)
    self.attackDir[key] = dirName(dir) -- extra swings do not steer the body
    if not forcedMult then
        self.clawNextFire[key] = frame + self:GetClawAttackDelay(player)
    end
end

function mod:UpdateLingeringClaws()
    if not self.lingeringClaws or #self.lingeringClaws == 0 then return end
    local frame = (Game() and Game():GetFrameCount()) or 0
    if frame % 2 ~= 0 then return end
    for i = #self.lingeringClaws, 1, -1 do
        local z = self.lingeringClaws[i]
        local owner = z.owner
        if frame > z.untilFrame or not owner or not owner:Exists()
            or safe(function() return owner:IsDead() end) then
            table.remove(self.lingeringClaws, i)
        else
            -- reuse the single-claw table created with the zone: with a high
            -- fire rate this used to allocate one table per zone per 2 ticks.
            self:MeleeHitVolley(owner, z.clawTbl or { z.claw }, z.origin, true)
        end
    end
end

function mod:GetClawAttackCount(player)
    if not self.hangedBuffUntil then self.hangedBuffUntil = {} end
    local count = 1
    -- Inner Eye: +2 (triple shot). Reverse Hanged Man gives the same effect.
    if safe(function() return player:HasCollectible(2) end)
        or (self.hangedBuffUntil[cid(player)] or 0) > ((Game() and Game():GetFrameCount()) or 0) then
        count = count + 2
    end
    -- Conjoined transformation (internally PLAYERFORM_BABY): +2.
    if safe(function() return player:HasPlayerForm(PlayerForm.PLAYERFORM_BABY) end) then count = count + 2 end
    -- Other multi-shot items, additive to the attack multiplier.
    if safe(function() return player:HasCollectible(153) end) then count = count + 3 end -- Mutant Spider
    if safe(function() return player:HasCollectible(245) end) then count = count + 1 end -- 20/20
    if safe(function() return player:HasCollectible(358) end) then count = count + 1 end -- The Wiz
    if count > 20 then count = 20 end
    return count
end

function mod:UpdateTearVolleys()
    for key, volley in pairs(self.tearVolley) do
        self.tearVolley[key] = nil
        local player = volley.player
        if player and safe(function() return player:Exists() end) and not player:IsDead() then
            local target = self:GetClawAttackCount(player)
            local have = #volley.dirs
            if have < target then
                local base = volley.dirs[1] or Vector(0, 1)
                local baseAngle = base:GetAngleDegrees()
                local spread = 18
                for i = have + 1, target do
                    local offset = (i - 1 - (target - 1) / 2) * spread
                    local a = math.rad(baseAngle + offset)
                    self:DoSwing(player, Vector(math.cos(a), math.sin(a)))
                end
            end
        end
    end
end

function mod:UpdateKnifeVolleys()
    for key, pending in pairs(self.knifeVolley) do
        self.knifeVolley[key] = nil
        if pending and pending.player and safe(function() return pending.player:Exists() end) then
            local count = self:GetClawAttackCount(pending.player)
            local tickMult = 1.5 + (count - 1)
            self:DoSwing(pending.player, pending.dir, tickMult)
        end
    end
end

function mod:UpdateKnifeDots()
    local now = (Game() and Game():GetFrameCount()) or 0
    for i = #self.knifeDots, 1, -1 do
        local d = self.knifeDots[i]
        if not d.player or not safe(function() return d.player:Exists() end) or now >= d.untilFrame then
            table.remove(self.knifeDots, i)
        else
            while d.nextTick <= now and d.nextTick < d.untilFrame do
                if d.claws then
                    self:MeleeHitVolley(d.player, d.claws, d.pos)
                else
                    self:MeleeHit(d.player, d.dir, d.reach,
                        (d.player.Damage or 3.5) * d.tickMult, d.pos)
                end
                d.nextTick = d.nextTick + 3
            end
        end
    end
end

function mod:UpdateMomKnifeClaw(player, forcedDir, forcedMult)
    if self:HoldBlocksClaw(player) then return end
    local key = cid(player)
    if self:HasClawOverride(player) then return end
    if not self.momKnifeMode[key] then return end
    if safe(function() return player:IsDead() end) then return end
    if self:IsFeared(player) then return end
    local dir = forcedDir or self:GetShootVector(player)
    if not dir then return end
    local frame = (Game() and Game():GetFrameCount()) or 0
    if not forcedMult and frame < (self.clawNextFire[key] or 0) then return end
    local damageMult = forcedMult or 1.0
    self:PlayClawSound()

    local count = self:GetClawAttackCount(player)
    -- Same rule as UpdateNormalClaw: Tractor Beam converts multi-shot into a
    -- damage multiplier; without it the claw keeps spawning one claw per shot.
    if safe(function() return player:HasCollectible(397) end) == true then
        if count > 1 then damageMult = damageMult * count end
        count = 1
    end
    self:AddLeadPencilAttacks(player, 1, dir)
    self:AddGreedEyeAttack(player, dir)
    local baseAngle = dir:GetAngleDegrees()
    local reach = self:GetReach(player)
    local claws = {}
    local visual = self:GetClawVisualSet(count)
    local firstVisual = true
    for i = 1, count do
        local offset = (i - 1 - (count - 1) / 2) * 18
        local a = math.rad(baseAngle + offset)
        local d = Vector(math.cos(a), math.sin(a))
        if visual[i] then
            self:DoSwing(player, d, nil, true, not firstVisual)
            firstVisual = false
        end
        claws[i] = { dir = d, reach = reach, damage = self:GetClawBaseDamage(player) * 0.5 * damageMult,
            procs = self:RollClawProcs(player), spawned = {}, hit = false }
    end
    self:StartKnifeDotVolley(player, claws, reach)
    self:FireSpiritSwordBeam(player, dir)
    self:FireFamiliarClaws(player, dir, count, true, damageMult)
    self:TryLokiHorns(player, dir)
    self:TryMomsEye(player, dir)
    self:TryEyeTumor(player)
    self:FireFoundSoulClaws(player, dir, count, true, damageMult)
    self.attackDir[key] = dirName(dir) -- extra swings do not steer the body
    if not forcedMult then
        local delay = math.max(1, math.floor(player.MaxFireDelay or 10))
        self.clawNextFire[key] = frame + delay
    end
end

function mod:RechargeMainFromEnergy(player, slot)
    if not player then return end
    slot = slot or 0
    local item = getActiveItem(player, slot)
    if not item or item == 0 then return end
    -- The starting pocket Fusion Bolt recovers on its own timer.
    if item == boltId and slot == (ActiveSlot and ActiveSlot.SLOT_POCKET or 2) then return end
    local base = self:GetBaseMaxCharge(player, slot)
    if base <= 0 then return end
    local normal = getCharge(player, slot)
    if normal >= base then return end

    local key = cid(player)
    local energy = self:GetEnergy(player)
    if energy <= 0 then return end
    local timed = self:IsTimedActive(player, slot)
    local unit = self:GetChargeUnit(player, slot)
    local maxTotal = self:GetActiveTotalMax(player, slot)
    local total = self:GetActiveTotal(player, slot)
    local addRaw = base - normal
    local use = timed and 1 or math.min(energy, addRaw)
    if use <= 0 then return end
    local add = timed and addRaw or use * unit
    local target = math.min(maxTotal, total + add)
    safe(function() player:SetActiveCharge(target, slot) end)

    -- Only energy that actually filled the NORMAL bar is consumed. Never
    -- spend energy to top up the Battery bar.
    local gained = math.max(0, getCharge(player, slot) - normal)
    local used = timed and ((gained > 0) and 1 or 0) or math.min(use, gained)
    if used > 0 then
        self.energy[key] = energy - used
        self:QueueBulbRefresh(player)
        self:Log("recharge from energy used=" .. tostring(used)
            .. " normal=" .. tostring(normal) .. "->" .. tostring(getCharge(player, slot))
            .. " energy=" .. tostring(self:GetEnergy(player)))
    end
end

function mod:TrackHeldActive(player)
    if not self:IsZekrom(player) then return end
    local data = player:GetData()
    local item = safe(function() return player:GetItemState() end)
    local slot = item and item > 0 and safe(function() return player:GetActiveItemSlot(item) end)
    if slot and slot >= 0 and slot <= 2 and getActiveItem(player, slot) == item then
        data.zkHeldActive = { item = item, slot = slot, total = self:GetActiveTotal(player, slot) }
    else
        data.zkHeldActive = nil
    end
end

function mod:FinishActiveRecharge(player)
    local data = player:GetData()
    local pending = data.zkActiveUse
    local use = pending or data.zkHeldActive
    data.zkHeldActive = nil
    if not use or getActiveItem(player, use.slot) ~= use.item then
        data.zkActiveUse = nil
        return
    end
    if self:GetActiveTotal(player, use.slot) < use.total then
        data.zkActiveUse = nil
        self:RechargeMainFromEnergy(player, use.slot)
    elseif pending and Game():GetFrameCount() > pending.frame then
        data.zkActiveUse = nil
    end
end

function mod:OnPostUseItem(itemId, rng, player, useFlags, slot, customVarData, discharge, remove)
    if self:EndingGuardActive() or not player or not self:IsZekrom(player) then return end
    if itemId == 422 then
        self.hourglassReset[cid(player)] = true
        return
    end
    if not discharge or remove or not slot or slot < 0 or slot > 2 then return end
    if getActiveItem(player, slot) ~= itemId then return end
    if UseFlag and UseFlag.USE_OWNED and (useFlags & UseFlag.USE_OWNED) == 0 then return end
    local data = player:GetData()
    data.zkActiveUse = data.zkActiveUse or {
        item = itemId, slot = slot, total = self:GetActiveTotal(player, slot),
        frame = Game():GetFrameCount(),
    }
end

function mod:OnBatteryBumCollision(slot, collider)
    if self:EndingGuardActive() then return end
    local player = collider:ToPlayer()
    if not player then return end
    self.bumCoinBefore = { slot = slot, player = player, coins = player:GetNumCoins() }
end

function mod:OnBatteryBumPaid(slot, collider)
    local payment = self.bumCoinBefore
    self.bumCoinBefore = nil
    if not payment or GetPtrHash(payment.slot) ~= GetPtrHash(slot) then return end
    local player = collider:ToPlayer()
    if not player or GetPtrHash(payment.player) ~= GetPtrHash(player)
        or player:GetNumCoins() >= payment.coins then return end
    slot:GetData().zkPayer = self:IsZekrom(player) and player or nil
end

function mod:BeforeBatteryBumUpdate(slot)
    local data = slot:GetData()
    local player = data.zkPayer
    if self:EndingGuardActive() or not player or not player:Exists() or player:IsDead() then return end
    local before = {}
    for activeSlot = 0, 2 do
        local desc = safe(function() return player:GetActiveItemDesc(activeSlot) end)
        before[activeSlot] = {
            item = getActiveItem(player, activeSlot),
            total = getCharge(player, activeSlot) + (desc and desc.BatteryCharge or 0),
        }
    end
    self.bumUpdate = { slot = slot, player = player, before = before }
end

function mod:OnPostEffectInit(effect)
    local payout = self.bumUpdate
    if not payout or effect.Variant ~= EffectVariant.BATTERY then return end
    local source = effect.SpawnerEntity or effect.Parent
    if not source or GetPtrHash(source) == GetPtrHash(payout.slot)
        or GetPtrHash(source) == GetPtrHash(payout.player) then
        payout.chargeEffect = true
    end
end

function mod:AfterBatteryBumUpdate(slot)
    local payout = self.bumUpdate
    self.bumUpdate = nil
    if not payout or GetPtrHash(payout.slot) ~= GetPtrHash(slot) then return end
    local player, applied, overflow = payout.player, 0, 0
    for activeSlot, before in pairs(payout.before) do
        if before.item and before.item ~= 0 and before.item == getActiveItem(player, activeSlot) then
            local desc = safe(function() return player:GetActiveItemDesc(activeSlot) end)
            local total = getCharge(player, activeSlot) + (desc and desc.BatteryCharge or 0)
            local cap = self:GetActiveTotalMax(player, activeSlot)
            if total > before.total and cap > 0 then
                local unit = self:GetChargeUnit(player, activeSlot)
                applied = applied + math.floor((total - before.total) / unit + 0.5)
                local excess = total - math.max(cap, before.total)
                if excess > 0 then
                    player:SetActiveCharge(total - excess, activeSlot)
                    overflow = overflow + math.floor(excess / unit + 0.5)
                end
            end
        end
    end
    if payout.chargeEffect and applied == 0 and not self:CanActiveAcceptCharge(player) then
        overflow = slot:GetDropRNG():RandomInt(3) + 1
    end
    self:AddEnergyRaw(player, overflow)
end

function mod:IsBeastAlive()
    for _, ent in ipairs(safe(function() return Isaac.GetRoomEntities() end) or {}) do
        if ent and ent:Exists() and not ent:IsDead() and ent.Type == 951 then
            return true
        end
    end
    return false
end

function mod:EndingGuardActive()
    if not self.endingGuard then return false end
    if self.endingGuard == "dogma" or self.endingGuard == "scene" then
        local room = safe(function() return Game():GetRoom() end)
        -- During the Dogma video the room is still clear; do NOT query room
        -- entities while the video/cutscene is running.
        if not room or safe(function() return room:IsClear() end) then
            return true
        end
        if self:IsBeastAlive() then
            self.endingGuard = nil
            self:Log("Beast fight started: ending guard off")
            return false
        end
    end
    return true
end

function mod:ResetAfterHourglass(player)
    if not player then return end
    local key = cid(player)
    self.clawNextFire[key] = 0
    self.attackStart[key] = nil
    self.attackUntil[key] = nil
    self.attackLife[key] = nil
    self.attackAnim[key] = nil
    self.attackDir[key] = nil
    self.hurtStart[key] = nil
    self.hurtUntil[key] = nil
    self.choc[key] = nil
    self.chocLastDir[key] = nil
    self.curseEye[key] = nil
    self.curseEyeQueue[key] = nil
    self.curseEyeLastDir[key] = nil
    self.deathStart[key] = nil
    self.currentAnim[key] = nil
    self.knifeVolley[key] = nil
    for i = #self.knifeDots, 1, -1 do
        if self.knifeDots[i].player == player then table.remove(self.knifeDots, i) end
    end
    local dir = safe(function() return player:GetFireDirection() end)
    local name = ({ [Direction.LEFT] = "Left", [Direction.UP] = "Up",
                    [Direction.RIGHT] = "Right", [Direction.DOWN] = "Down" })[dir] or "Down"
    safe(function()
        local spr = player:GetSprite()
        spr:Play("Idle" .. name, true)
        spr:SetFrame(0)
    end)
    self:Log("glowing hourglass state reset")
end

function mod:OnPostUpdate()
    if self:EndingGuardActive() then return end
    if not self.postStarted then
        self.postStarted = true
        self:Log("post update start")
    end
    local game = Game()
    if not game then return end
    local roomNow = safe(function() return game:GetRoom() end)
    local levelNow = safe(function() return game:GetLevel() end)
    if not roomNow or not levelNow then return end
    local roomTypeNow = safe(function() return roomNow:GetType() end)
    local stageNow = safe(function() return levelNow:GetStage() end)
    if roomTypeNow == 0 or (stageNow and stageNow <= 0) then return end
    if not self.hourglassReset then self.hourglassReset = {} end
    if self.forceLevelResetAt
        and ((game:GetFrameCount()) or 0) >= self.forceLevelResetAt then
        self.forceLevelResetAt = nil
        self.forceLevelReset = true
    end
    if self.forceLevelReset then
        self.forceLevelReset = false
        for i = 0, game:GetNumPlayers() - 1 do
            local rp = safe(function() return Isaac.GetPlayer(i) end)
            if rp and self:IsZekrom(rp) then
                self:ResetLevelVisualState(rp)
                self:Log("force level visual reset")
            end
        end
    end
    local diceNow = roomTypeNow == ((RoomType and RoomType.ROOM_DICE) or 21)
    if diceNow and not self.wasDiceRoom then
        self:Log("entered dice room")
    elseif self.wasDiceRoom and not diceNow then
        self.forceLevelReset = true
        self:Log("left dice room: force reset")
    end
    self.wasDiceRoom = diceNow
    self:UpdateRoomClear()
    self:UpdateFamiliarClaws()
    for i = 0, game:GetNumPlayers() - 1 do
        local p = safe(function() return Isaac.GetPlayer(i) end)
        if p and self:IsZekrom(p) then
            local pkey = cid(p)
            local ptr = GetPtrHash(p)
            local frameNow = (Game() and Game():GetFrameCount()) or 0
            if not self.playerPtr[pkey] then
                self.playerPtr[pkey] = ptr
            elseif self.playerPtr[pkey] ~= ptr and frameNow > 10 then
                self.playerPtr[pkey] = ptr
                self:ResetLevelVisualState(p)
                self:Log("player entity changed: visual state reset")
            end
            if not self.initDone[pkey] then
                self:ResetPlayerState(p)
                self:EnsureFlight(p)
                self:Log("deferred player init")
            end
            if self.hourglassReset[pkey] then
                self.hourglassReset[pkey] = nil
                self:ResetAfterHourglass(p)
            end
            if self.pendingBulbRefresh and self.pendingBulbRefresh[pkey] then
                self.pendingBulbRefresh[pkey] = nil
                self:RefreshBulbStats(p)
            end
            if self.pendingOneShotCharge[pkey] then
                self.pendingOneShotCharge[pkey] = nil
                self:RechargeOneShotFromEnergy(p)
            end
            self:FinishActiveRecharge(p)
            local holdingItem = self:HoldBlocksClaw(p)
            if holdingItem then
                self.mawCharge[pkey] = nil
                self.choc[pkey] = nil
                self.curseEye[pkey], self.curseEyeQueue[pkey] = nil, nil
                self.tearVolley[pkey], self.knifeVolley[pkey] = nil, nil
            else
                self:UpdateMawCharge(p)
            end
            self:UpdateMomKnifeState(p)
            self:UpdateBoltRoom(p)
            self:UpdateInvincibleShield(p)
            self:UpdateNeptune(p)
            if not holdingItem and not self:UpdateCurseEye(p) then
                if not self:UpdateChocolateMilk(p) then
                    self:UpdateNormalClaw(p)
                    self:UpdateMomKnifeClaw(p)
                end
            end
            self:UpdateExpression(p)
        end
    end
    -- Vanilla camera aim shift is allowed while shooting. Once the attack key
    -- is released, snap the focus back to Zekrom's body once.
    local camPlayer = safe(function() return Isaac.GetPlayer(0) end)
    if camPlayer and self:IsZekrom(camPlayer) then
        if not self.cameraShootHeld then self.cameraShootHeld = {} end
        local camKey = cid(camPlayer)
        local held = self:IsShootHeld(camPlayer)
        if self.cameraShootHeld[camKey] and not held then
            local camera = safe(function() return game:GetCamera() end)
            if camera then
                safe(function() camera:SetFocusPosition(camPlayer.Position) end)
            end
        end
        self.cameraShootHeld[camKey] = held
    end

    self:UpdateKnifeVolleys()
    self:UpdateKnifeDots()
    self:UpdateLingeringClaws()
    self:UpdateJacobWaves()
    self:TrackBombs()
    local frameNow = safe(function() return game:GetFrameCount() end) or 0
    if frameNow % 60 == 0 then
        for i = 0, game:GetNumPlayers() - 1 do
            local p = safe(function() return Isaac.GetPlayer(i) end)
            if p and self:IsZekrom(p) then
                local v = self:GetEnergy(p)
                self.lastKnownEnergy = v
                if v ~= self.lastSavedEnergy then
                    self.lastSavedEnergy = v
                    safe(function() self:SaveData(tostring(math.floor(v))) end)
                    self:Log("energy autosave=" .. tostring(math.floor(v)))
                end
                break
            end
        end
    end
    for i = 0, game:GetNumPlayers() - 1 do
        local player = safe(function() return Isaac.GetPlayer(i) end)
        if player and player:Exists() and self:IsZekrom(player) then
            local key = cid(player)
            self.lastKnownEnergy = self:GetEnergy(key)
            self:EnsureFlight(player)
            self:ConvertChargeOverflow(player)

            -- Item/health setup is deferred until the run is fully initialized;
            -- adding collectibles inside MC_POST_PLAYER_INIT can crash the game.
            if self.pendingSetup[key] and ((Game() and Game():GetFrameCount()) or 0) > 10 then
                self.pendingSetup[key] = nil
                self:EnsureBlackHearts(player)
                self:ApplyInitialSize(player)
                self:EnsureFusionBolt(player)
                self:QueueBulbRefresh(player)
                safe(function() player:ClearCostumes() end)
            end
            -- Costume graphics: the anm2's own sheet path is not resolved by the
            -- engine here, so point the loaded costume sprite at the real PNG.
            local frame = (Game() and Game():GetFrameCount()) or 0
            if RUNTIME_COSTUME_FIX and not self.costumeFixed[key] and frame > 10 and frame % 15 == 0 then
                if self:FixCostumeGraphics(player) then
                    self.costumeFixed[key] = true
                    self:Log("costume graphics fixed")
                end
            end
            if not self.fusionEnsured[key] and frame > 12 then
                self.fusionEnsured[key] = true
                self:EnsureFusionBolt(player)
            end
            -- Avoid item configuration scans in render and during save restore.
            if frame > 10 then self:UpdateEnergyMeter(player, key) end
            self:TrackSize(player)
            local ssNow = safe(function() return player.ShotSpeed end) or 1.0
            local ssPrev = self.lastShotSpeed[key]
            if ssPrev and math.abs(ssNow - ssPrev) > 0.001 then
                safe(function() player:AddCacheFlags(CacheFlag.CACHE_DAMAGE) end)
                safe(function() player:EvaluateItems() end)
            end
            self.lastShotSpeed[key] = ssNow
            -- Detect a lost half-heart: the vanilla player sprite has no Hurt
            -- animation, so drive the costume's Hurt frames ourselves.
            local hp = 0
            safe(function() hp = hp + (player:GetHearts() or 0) end)
            safe(function() hp = hp + (player:GetSoulHearts() or 0) end)
            safe(function() hp = hp + (player:GetBoneHearts() or 0) end)
            local prevHp = self.lastHp[key]
            if not ModCallbacks.MC_POST_ENTITY_TAKE_DMG and prevHp and hp < prevHp and not safe(function() return player:IsDead() end) then
                self.hurtStart[key] = frame
                self.hurtUntil[key] = frame + 8
            end
            self.lastHp[key] = hp

            -- Items must never alter the character's appearance.
            if not self.cosmeticTick[key] or frame - self.cosmeticTick[key] > 30 then
                self.cosmeticTick[key] = frame
                safe(function() player:ClearCostumes() end)
            end

            -- Charging overflow from Battery Pack.
            local packs = safe(function() return player:GetCollectibleNum(ID_BATTERY_PACK) end) or 0
            local prev = self.packCount[key]
            if prev and packs > prev then
                self:AddEnergy(player, 12 * (packs - prev))
                self:Log("Battery Pack +" .. tostring(12 * (packs - prev)))
            end
            self.packCount[key] = packs

            -- Refresh bulb buffs when charge or energy total changes.
            local total = self:GetBulbStacks(player)
            if self.lastTotal[key] ~= total then
                self.lastTotal[key] = total
                self:QueueBulbRefresh(player)
            end
        end
    end
end

-- ============================================================ cosmetics
-- Items must never change Zekrom's appearance. Cancel vanilla item costumes;
-- DrawBody provides the visible body.
function mod:OnPreAddCostume(itemConfig, player)
    if player and self:IsZekrom(player) and itemConfig then
        -- Only Zekrom uses the separately rendered giant sprite, and it is
        -- drawn by DrawBody. The engine's big_isaac costume is blocked for the
        -- same reason the item costumes are: it would stack a second body on
        -- top of the drawn one for the whole Mega Mush effect.
        -- (Returning true blocks the costume; the 02:26 log confirms the engine
        -- never loaded the old zekrom_mega costume anm2.)
        if safe(function() return itemConfig.ID end) == MEGA_MUSH_ID then return true end
        local t = safe(function() return itemConfig.Type end)
        if t == ItemType.ITEM_PASSIVE or t == ItemType.ITEM_TRINKET or t == ItemType.ITEM_ACTIVE then
            return true
        end
    end
end

-- ============================================================ player init / levels
function mod:ResetPlayerState(player)
    local key = cid(player)
    -- Never reset an existing in-run energy value on respawn/re-init; only a
    -- genuinely new run starts from startEnergy.
    if self.energy[key] == nil then
        self.energy[key] = self.startEnergy or 0
    end
    self.initDone[key] = true
    self.lastTotal[key] = 0
    self.packCount[key] = safe(function() return player:GetCollectibleNum(ID_BATTERY_PACK) end) or 0
    self.batteryCount[key] = nil
    self.pendingSetup[key] = true
    self.costumeFixed[key] = nil
    self.cosmeticTick[key] = nil
    self.attackUntil[key] = nil
    self.attackStart[key] = nil
    self.attackLife[key] = nil
    self.attackDir[key] = nil
    self.attackAnim[key] = nil
    self.clawToggle[key] = nil
    self.lastHp[key] = nil
    self.hurtStart[key] = nil
    self.hurtUntil[key] = nil
    self.sizeApplied[key] = nil
    self.sizeValue[key] = nil
    self.sizeMod[key] = nil
    self.sizeBaseline[key] = nil
    self.sizeInit[key] = nil
    self.lastSize[key] = nil
    self.lastSpriteScale[key] = nil
    self.rebaseUntil[key] = nil
    self.statBase[key] = nil
    self.statApplied[key] = nil
end

function mod:EnsureDrawSprite(key, path)
    path = path or DRAW_ANM2
    if self.drawSprites[key] ~= nil then return self.drawSprites[key] ~= false end
    local spr = safe(function() return Sprite() end)
    if not spr then
        self.drawSprites[key] = nil
        return false
    end
    safe(function() spr:Load(path, true) end)
    local loaded = safe(function() return spr:IsLoaded() end)
    if loaded then
        self.drawSprites[key] = spr
        self:Log("draw sprite loaded: " .. tostring(safe(function() return spr:GetFilename() end)))
        return true
    end
    self.drawSprites[key] = nil
    self:Log("WARN: failed to load draw sprite " .. path)
    return false
end

function mod:FixCostumeGraphics(player)
    local descs = safe(function() return player:GetCostumeSpriteDescs() end)
    if not descs then return false end
    for i = 1, #descs do
        local d = descs[i]
        local spr = safe(function() return d:GetSprite() end)
        local fn = spr and safe(function() return spr:GetFilename() end)
        if type(fn) == "string" and fn:lower():find("costume_zekrom", 1, true) then
            local ok = safe(function()
                return spr:ReplaceSpritesheet(0, "characters/costumes/character_zekrom_body.png")
            end)
            safe(function() spr:LoadGraphics() end)
            self.costumeSprites[cid(player)] = spr
            local anim = safe(function() return player:GetSprite():GetAnimation() end)
            if anim and anim ~= "" then
                safe(function() spr:Play(anim, true) end)
            end
            return ok == true
        end
    end
    return false
end

function mod:OnPlayerInit(player)
    self:ResolveTypes()
    if not self:IsZekrom(player) then return end
    -- Do not touch player inventory/state in MC_POST_PLAYER_INIT: the game is
    -- still restoring the continued run at this point. Defer to POST_UPDATE.
    self:Log("player init deferred; type=" .. tostring(player:GetPlayerType())
        .. " bolt=" .. tostring(boltId) .. " swing=" .. tostring(swingVariant))
end

function mod:ResetLevelVisualState(player)
    if not player then return end
    local key = cid(player)
    self.tearsDisabled[key] = nil
    self.techLaserDisabled[key] = nil
    -- Restore Lung's native weapon before dropping the bookkeeping: clearing the
    -- flag alone would leave the weapon type disabled for the rest of the run.
    if self.lungDisabled[key] then
        local lungWeapon = WeaponType and WeaponType.WEAPON_MONSTROS_LUNGS
        if lungWeapon then
            safe(function() player:EnableWeaponType(lungWeapon, true) end)
        end
        self.lungDisabled[key] = nil
    end
    -- The player sprite can be rebuilt on respawn / level change, which drops
    -- the per-layer spritesheet replacement; force it to be applied again.
    self.glowFixed[key] = nil
    self.invincibleShield[key] = nil
    self.shieldNextFx[key] = nil
    self.shieldSprites[key] = nil
    self.itHurtsWindow[key] = nil
    self.neptuneCharge[key] = nil
    self.mawCharge[key] = nil
    self.pendingOneShotCharge[key] = nil
    self.momKnifeMode[key] = nil
    self.momKnifeCount[key] = nil
    self.spiritSwordMode[key] = nil
    self.trisagionMode[key] = nil
    self.clawNextFire[key] = nil
    self.attackUntil[key] = nil
    self.attackStart[key] = nil
    self.attackLife[key] = nil
    self.attackDir[key] = nil
    self.attackAnim[key] = nil
    self.currentAnim[key] = nil
    self.bodyFrame[key] = nil
    self.deathStart[key] = nil
    self.drawSprites[key] = nil
    self.drawSprites["giant:" .. key] = nil
    self.currentAnim["giant:" .. key] = nil
    self.bodySprites[key] = nil
    self.costumeSprites[key] = nil
    self.bodyDrawnFrame[key] = nil
    self.pendingSetup[key] = true
end

function mod:OnNewLevel()
    self.forceLevelReset = true
    if (self.endingGuard == "scene" or self.endingGuard == "chest")
        and not self.pendingNightmareEnding then
        local stale = self.endingGuard
        self.endingGuard = nil
        self:Log("cleared stale ending guard on new level: " .. tostring(stale))
    end
    self:Log("new level begin")
    self:ResolveTypes()
    self.clearGranted = {}
    self.jacobWaves = {}
    self.roomChargeStart = {}
    self.choc = {}
    self.chocLastDir = {}
    self.curseEye = {}
    self.curseEyeQueue = {}
    self.curseEyeLastDir = {}
    self.hourglassReset = {}
    self.trisagionMode = {}
    self.curseEye = {}
    self.curseEyeQueue = {}
    self.curseEyeLastDir = {}
    self.boltFirstUsed = {}
    self.boltRoomIdx = {}
    self.voltThreshold = {}
    self.boltLadderActive = {}
    self.lastChargeGainFrame = {}
    local game = Game()
    if not game then return end
    for i = 0, game:GetNumPlayers() - 1 do
        local player = safe(function() return Isaac.GetPlayer(i) end)
        if player and self:IsZekrom(player) then
            self:ResetLevelVisualState(player)
            self:EnsureFlight(player)
            self:ApplyInitialSize(player)
            self:EnsureFusionBolt(player)
            local k = cid(player)
            local cap = self:GetEnergyCap(player)
            if (self.energy[k] or 0) > cap then self.energy[k] = cap end
            if self.energy[k] == nil then self.energy[k] = 0 end
            self:Log("new level energy=" .. tostring(self:GetEnergy(player))
                .. " cap=" .. tostring(cap) .. " x=" .. tostring(self:CountBatteryItems(player)))
        end
    end
end

function mod:OnPreGameExit(shouldSave)
    local value = self.lastKnownEnergy or self.startEnergy or 0
    local game = Game()
    if game then
        for i = 0, game:GetNumPlayers() - 1 do
            local player = safe(function() return Isaac.GetPlayer(i) end)
            if player and self:IsZekrom(player) then
                value = self:GetEnergy(player)
                break
            end
        end
    end
    safe(function() self:SaveData(tostring(math.floor(value))) end)
    self:Log("energy save=" .. tostring(math.floor(value)) .. " shouldSave=" .. tostring(shouldSave))
end

function mod:OnGameStarted(isContinued)
    self.bumUpdate, self.bumCoinBefore = nil, nil
    self:Log("game start begin continued=" .. tostring(isContinued))
    self:ResolveTypes()
    self.runSerial = self.runSerial + 1
    self.clawInventoryFrame = nil
    self.energyMeters = {}
    self.energy = {}
    self.tearVolley = {}
    self.knifeVolley = {}
    self.knifeDots = {}
    self.momKnifeMode = {}
    self.momKnifeCount = {}
    self.spiritSwordMode = {}
    self.endingGuard = false
    self.pendingNightmareEnding = false
    self.tearsDisabled = {}
    self.techLaserDisabled = {}
    self.lungDisabled = {}
    self.clawSoundId = nil
    self.cameraShootHeld = {}
    self.clawNextFire = {}
    self.c531Shots = {}
    self.jacobWaves = {}
    self.leadPencilCount = {}
    self.greedEyeCount = {}
    self.boltInitialized = {}
    self.continuedRun = isContinued == true
    self.voltDamage = {}
    self.voltThreshold = {}
    self.clearRoom = nil
    self.clearWas = false
    self.clearGranted = {}
    self.roomChargeStart = {}
    self.choc = {}
    self.chocLastDir = {}
    self.curseEye = {}
    self.curseEyeQueue = {}
    self.curseEyeLastDir = {}
    self.hourglassReset = {}
    self.trisagionMode = {}
    self.curseEye = {}
    self.curseEyeQueue = {}
    self.curseEyeLastDir = {}
    self.boltFirstUsed = {}
    self.boltRoomIdx = {}
    self.boltLadderActive = {}
    self.lastChargeGainFrame = {}
    self.greedWave = nil
    self.initDone = {}
    self.playerPtr = {}
    self.pendingSetup = {}
    self.sizeApplied = {}
    self.sizeValue = {}
    self.sizeMod = {}
    self.sizeBaseline = {}
    self.sizeInit = {}
    self.lastSize = {}
    self.lastSpriteScale = {}
    self.rebaseUntil = {}
    self.statBase = {}
    self.statApplied = {}
    self.lastShotSpeed = {}
    self.lastTotal = {}
    self.batteryCount = {}
    self.batteryIds = nil
    self.batteryTrinketIds = nil
    self.packCount = {}
    self.killCount = {}
    self.rings = {}
    self.costumeFixed = {}
    self.glowFixed = {}
    self.invincibleShield = {}
    self.shieldNextFx = {}
    self.shieldSprites = {}
    self.itHurtsWindow = {}
    self.neptuneCharge = {}
    self.invincibleCache = {}
    self.costumeSprites = {}
    self.bodySprites = {}
    self.cacheFrame, self.clawTargets = -1, nil
    self.drawSprites = {}
    self.currentAnim = {}
    self.bodyFrame = {}
    self.clawDrawnFrame = {}
    self.clawInWater = {}
    self.renderDrawn = {}
    self.transitionBodyFrame = {}
    self.bodyDrawnFrame = {}
    self.lastPostRenderFrame = -100
    self.forceLevelReset = nil
    self.forceLevelResetAt = nil
    self.wasDiceRoom = false
    self.attackUntil = {}
    self.attackStart = {}
    self.attackLife = {}
    self.attackDir = {}
    self.attackAnim = {}
    self.clawToggle = {}
    self.lingeringClaws = {}
    self.lastHp = {}
    self.hurtStart = {}
    self.hurtUntil = {}
    self.fusionEnsured = {}
    self.cosmeticTick = {}
    self.startEnergy = 0
    self.energyApplied = {}
    self.lastSavedEnergy = nil
    self.lastKnownEnergy = 0
    if isContinued then
        local raw = safe(function() return self:LoadData() end)
        local n = tonumber(raw)
        if not n and type(raw) == "string" then
            n = tonumber(raw:match("%-?%d+"))
        end
        if n and n > 0 then self.startEnergy = math.floor(n) end
        self:Log("energy load raw=" .. tostring(raw) .. " value=" .. tostring(self.startEnergy))
    end
    self.lastSavedEnergy = self.startEnergy
    self.lastKnownEnergy = self.startEnergy
    local gameNow = Game()
    if gameNow then
        for i = 0, gameNow:GetNumPlayers() - 1 do
            local p = safe(function() return Isaac.GetPlayer(i) end)
            if p and self:IsZekrom(p) then
                local k = cid(p)
                self.energy[k] = self.startEnergy
                self.energyApplied[k] = true
            end
        end
    end
    self:Log("init ok; player=" .. tostring(playerType) .. " bolt=" .. tostring(boltId)
        .. " swing=" .. tostring(swingVariant) .. " continued=" .. tostring(isContinued))
end

-- ============================================================ rendering
function mod:OnPlayerRender(player, offset)
    if self:EndingGuardActive() then return end
    if not player or not self:IsZekrom(player) then return end
    -- Dead bodies are rendered from MC_POST_RENDER; the engine normally stops
    -- calling MC_POST_PLAYER_RENDER once the player is dead.
    if safe(function() return player:IsDead() end) then return end
    local game = Game()
    if not game then return end
    local rr = safe(function() return game:GetRoom() end)
    local rl = safe(function() return game:GetLevel() end)
    if not rr or not rl then return end
    local rrType = safe(function() return rr:GetType() end)
    local rlStage = safe(function() return rl:GetStage() end)
    if rrType == 0 or (rlStage and rlStage <= 0) then return end

    -- Only the above-water pass uses the same screen space as WorldToScreen.
    local rm = safe(function() return rr:GetRenderMode() end) or 0
    if rm == 2 or rm == 4 or rm == 5 then return end
    self:DrawBody(player, rm == 3)
    self:DrawClaws(player, false)
    -- In a flooded room the claw gets a second, watery-tinted copy of itself
    -- (the reflection filter) drawn right on top; same shape, same place.
    if rm == 3 then self:DrawClaws(player, true) end
    -- Remember that the swings were already drawn this frame: the hurt flicker
    -- skips this whole callback, and the post-render pass draws the claws then.
    local frame = safe(function() return game:GetFrameCount() end) or 0
    self.clawDrawnFrame[cid(player)] = frame
    self.clawInWater[cid(player)] = (rm == 3)
    self:RenderShield(player)

    -- Mirror world: never flip the character sprite, no extra reflection copy.
    local mirror = self:IsMirrorWorld()
    if mirror then
        safe(function() player:GetSprite().FlipX = false end)
        safe(function() if player.SpriteScale.X < 0 then player.SpriteScale = Vector(-player.SpriteScale.X, player.SpriteScale.Y) end end)
    end
end

-- The Zekrom skin is a fully transparent sheet so the vanilla body is invisible.
-- The invincibility shield (Book of Shadows, Gamekid, My Little Unicorn, ...) is
-- drawn by the engine on the player's "glow" layer straight from that sheet, so
-- it disappeared along with the body. ReplaceSpritesheet only affects the layer
-- it is given, so point just the glow layer back at the vanilla sheet and leave
-- the body transparent.
local GLOW_LAYER = (PlayerSpriteLayer and PlayerSpriteLayer.SPRITE_GLOW) or 0
local GLOW_SHEET = "characters/costumes/character_001_isaac.png"

function mod:EnsureGlowLayer(player)
    local key = cid(player)
    if self.glowFixed[key] then return end
    local spr = safe(function() return player:GetSprite() end)
    if not spr then return end
    local ok = safe(function()
        return spr:ReplaceSpritesheet(GLOW_LAYER, GLOW_SHEET)
    end)
    -- Repentance+ returns false when the sheet is already the requested one,
    -- which is a success for our purposes; only a nil result can mean the call
    -- itself failed.
    if ok ~= nil then
        safe(function() spr:LoadGraphics() end)
        self.glowFixed[key] = true
        self:Log("glow layer restored for shield rendering")
    end
end

local function motionPose(ps, name, frame)
    if not name then return end
    local n = name:lower()
    local warp = n:find("teleport", 1, true)
    if not warp and not n:find("jump", 1, true) then return end
    local len = safe(function() return ps:GetCurrentAnimationData():GetLength() end) or 20
    local t = math.min(1, math.max(0, frame / math.max(1, len - 1)))
    if warp then
        if n:find("down", 1, true) or n:find("in", 1, true) then
            t = 1 - t
        elseif not n:find("up", 1, true) and not n:find("out", 1, true) then
            t = math.sin(math.pi * t)
        end
        return "HeadDownCharge", math.floor(t * 11), 1 - .96*t, 1 + .6*t,
            26*t, Color(1,1,1,1-t*t,0,.5*t,.8*t), math.floor(19*t)
    end
    local h = 4*t*(1-t)
    if n:find("out", 1, true) or n:find("up", 1, true) then
        h = t*(2-t)
    elseif n:find("in", 1, true) or n:find("down", 1, true) then
        h = 1-t*t
    end
    local squash = math.sin(3*math.pi*t)
    return "WalkDown", math.floor(t*6)%6, 1+.12*squash, 1-.14*squash, 34*h, nil, math.floor(19*t)
end


function mod:DrawBody(player, inWater)
    local game = Game()
    if not game then return end
    local key = cid(player)
    if not self.deathStart then self.deathStart = {} end
    self:EnsureGlowLayer(player)
    local ps = safe(function() return player:GetSprite() end)
    local panim = ps and safe(function() return ps:GetAnimation() end)
    local state = player:GetData()
    local since = game:GetFrameCount() - (state.zkMegaStart or -100)
    local giant = safe(function() return player:GetEffects():HasCollectibleEffect(MEGA_MUSH_ID) end)
        or (ps and safe(function() return ps:GetFilename():lower():find("big_isaac", 1, true) end))
        or (panim == "TransformBack" and state.zkWasGiant)
        or (panim == "Transform" and since >= 0 and since < 45)
    state.zkWasGiant = giant == true or type(giant) == "number"
    -- Grow / shrink tween. The old morph ran through Transform / TransformBack
    -- frames of the dropped mega_armor.anm2; the same poses now come from the
    -- body sheet, so the size change is interpolated instead of swapped.
    local target = giant and 1 or 0
    local gt = state.zkGiantT or target
    gt = gt + (target - gt) * .18
    if math.abs(target - gt) < .02 then gt = target end
    state.zkGiantT = gt
    local hd = gt > .02
    local slot = key
    if hd and self:EnsureDrawSprite("giant:" .. key, GIANT_ANM2) then
        slot = "giant:" .. key
    else
        -- Missing HD sheet (or not giant): the native sheet is drawn at full
        -- scale, so the sheet factor must not be applied to it.
        hd = false
    end
    if slot == key and not self:EnsureDrawSprite(key) then return end
    local spr = self.drawSprites[slot]
    local pframe = ps and (safe(function() return ps:GetFrame() end) or 0) or 0
    local pose, index, sx, sy, lift, tint, motionFrame = motionPose(ps, panim, pframe)
    local now = 0
    safe(function() now = game:GetFrameCount() end)
    local anim, frame = "HeadDown", pframe
    local dead = safe(function() return player:IsDead() end) == true
    local expression,idx,flash=self:Expression(player,panim,pframe,now)
    if dead then
        self.deathStart[key] = self.deathStart[key] or now
        local elapsed = now - self.deathStart[key]
        if elapsed < 24 then
            anim, frame = "Death", math.floor(elapsed / 2)
        else
            anim, frame = "Dead", 0
        end
    elseif panim == "Appear" or panim == "WakeUp" then
        -- Follow the player animation directly so an interrupted entrance
        -- immediately hands control back to movement or combat.
        anim, frame = "WakeUp", math.min(39, pframe)
        sx, sy, lift, tint = nil, nil, nil, nil
    elseif pose then
        anim, frame = pose, index
    elseif panim == "Death" or panim == "Dead" then
        self.deathStart[key] = nil
        anim, frame = panim, pframe
    elseif now <= (self.hurtUntil[key] or -1) then
        anim = "Hurt"
        local elapsed = now - (self.hurtStart[key] or now)
        frame = math.min(1, math.floor(elapsed / 4))
    elseif panim=="Hurt" or panim=="Hit" then
        anim,frame="Hurt",math.min(1,math.floor(pframe/4))
    elseif expression and expression:match("^Head%a+Charge$") then
        anim,frame=expression,idx
    elseif expression and self:EnsureDrawSprite("gesture:"..key,gestures) then
        slot="gesture:"..key
        spr=self.drawSprites[slot]
        anim,frame,tint=expression,idx,flash
    elseif now <= (self.attackUntil[key] or -1) then
        local kind = self.attackAnim[key] or "Shoot"
        anim = "Head" .. (self.attackDir[key] or "Down") .. kind
        local frames = (kind == "Charge") and 12 or 15
        local life = self.attackLife[key] or 12
        local elapsed = now - (self.attackStart[key] or now)
        frame = math.min(frames - 1, math.floor(elapsed / life * frames))
    elseif panim and panim:match("^Head%a+Charge") then
        -- Do not re-import a native head overlay driven by movement.
        local facing=player:GetData().zkDir or player:GetData().zkLiftDir
        anim,frame="Head"..(facing or "Down"),0
    elseif panim and HAVE_ANIM[panim] then
        anim, frame = panim, pframe
    end
    if anim == "HeadDown" then frame = 0 end
    if not dead then self.deathStart[key] = nil end
    if dead then sx, sy, lift, tint = nil, nil, nil, nil end
    if self.currentAnim[slot] ~= anim then
        safe(function() spr:Play(anim, true) end)
        self.currentAnim[slot] = anim
    end
    safe(function() spr:SetFrame(anim, frame) end)
    local baseSc = math.abs(player.SpriteScale.X)
    baseSc = math.max(.5, math.min(2.5, baseSc))
    -- worldSc is the on-screen body size, drawSc converts it to the sheet that
    -- is actually being drawn: the HD sheet is GIANT_SHEET_FACTOR times denser,
    -- so the same on-screen size needs a smaller scale value. Gesture sprites
    -- and the fallback body sheet are native resolution and keep full scale.
    local worldSc = baseSc + (GIANT_SCALE - baseSc) * gt
    local usingHd = slot == "giant:" .. key
    local drawSc = usingHd and worldSc / GIANT_SHEET_FACTOR or worldSc
    local function drawAt(point)
        spr:Render(point, Vector.Zero, Vector.Zero)
    end
    local sp = Isaac.WorldToScreen(player.Position)
    local y = Vector(0, (lift or 0)*worldSc)
    local xScale, yScale = drawSc*(sx or 1), drawSc*(sy or 1)
    if inWater then
        spr.Scale = Vector(xScale, -yScale)
        spr.Color = Color(.6,.8,1,.35*(tint and tint.A or 1))
        safe(drawAt, sp+y)
    end
    spr.Scale = Vector(xScale, yScale)
    spr.Color = tint or Color(1,1,1,1)
    safe(drawAt, sp-y)
    if not dead and not pose then self:Details(player,anim,now,sp-y,worldSc,giant) end
end

-- Cache the tile sequence until the capacity or charge changes. Each base
-- bank and four-cell extension takes one draw, independent of filled cells.
function mod:UpdateEnergyMeter(player, key)
    local cells, rows = self:GetEnergyLayout(player)
    local value = math.max(0, math.floor(self:GetEnergy(key)))
    self.energyMeters = self.energyMeters or {}
    local old = self.energyMeters[key]
    if old and old.cells == cells and old.rows == rows and old.value == value then return end
    local pitch = cells <= 14 and 8 or cells <= 26 and 5 or 3
    local meter = { cells=cells, rows=rows, value=value, parts={} }
    local function put(name, x, y)
        meter.parts[#meter.parts+1] = { name=name, x=x, y=y }
    end
    for row = 0, rows-1 do
        local bank = row == 0 and "A" or "B"
        local x, i = 15, 0
        while i < cells do
            local n = i == 0 and 6 or 4
            local filled = math.max(0, math.min(n, value - row*cells - i))
            put(bank .. pitch .. "x" .. n .. "f" .. filled, x, row*12)
            x, i = x + pitch*n + 1, i+n
        end
        put("Cap" .. bank, x, row*12)
        meter.width = x+5
    end
    put("Core", 0, rows == 1 and -2 or 4)
    self.energyMeters[key] = meter
end

function mod:DrawEnergyMeter(meter, x, y, maxWidth)
    if not meter then return end
    if self.energySprite == nil then
        self.energySprite = safe(function()
            local spr = Sprite()
            spr:Load("gfx/ui/zekrom_meter.anm2", true)
            if spr:IsLoaded() then return spr end
        end) or false
    end
    local spr = self.energySprite
    local cap = meter.cells * meter.rows
    local scale = math.min(1, maxWidth/meter.width)
    if spr then
        spr.Scale = Vector(scale, 1)
        for _, part in ipairs(meter.parts) do
            spr:SetFrame(part.name, 0)
            spr:Render(Vector(x+math.floor(part.x*scale+.5), y+part.y), Vector.Zero, Vector.Zero)
        end
    end
    -- Report overflow after an item loss without mutating stored energy.
    if not spr or scale < 1 or meter.value > cap then
        local offset = spr and math.ceil(meter.width*scale)+3 or 0
        Isaac.RenderText(meter.value .. "/" .. cap, x+offset, y, .75, .95, 1, 1)
    end
end

-- The hurt invincibility flicker skips MC_POST_PLAYER_RENDER entirely, so the
-- mod's claw swings vanished together with the body on those frames. They are
-- effects, not the character: if the player render never ran this frame, draw
-- the pending swings from the post-render pass instead. The frame marker is
-- only set by the player-render path, so a frame is never drawn twice.
function mod:DrawClawsForSkippedPlayers()
    local game = Game()
    if not game then return end
    local frame = safe(function() return game:GetFrameCount() end) or 0
    local count = math.max(1, safe(function() return game:GetNumPlayers() end) or 1)
    for i = 0, count - 1 do
        local p = safe(function() return Isaac.GetPlayer(i) end)
        if p and self:IsZekrom(p) and not safe(function() return p:IsDead() end) then
            local key = cid(p)
            if self.clawDrawnFrame[key] ~= frame then
                self:DrawClaws(p, false)
                if self.clawInWater[key] then self:DrawClaws(p, true) end
            end
        end
    end
end

function mod:OnRenderHUD()
    if self:EndingGuardActive() then return end
    local game = Game()
    if not game then return end
    local hudRoom = safe(function() return game:GetRoom() end)
    local hudLevel = safe(function() return game:GetLevel() end)
    if not hudRoom or not hudLevel then return end
    local hudType = safe(function() return hudRoom:GetType() end)
    local hudStage = safe(function() return hudLevel:GetStage() end)
    if hudType == 0 or (hudStage and hudStage <= 0) then return end
    local count = math.max(1, safe(function() return game:GetNumPlayers() end) or 1)
    -- Claws survive the hurt flicker; HUD and dead bodies are drawn afterwards.
    self:DrawClawsForSkippedPlayers()
    -- Dead bodies are not rendered by the engine's player-render callback.
    for i = 0, count - 1 do
        local p = safe(function() return Isaac.GetPlayer(i) end)
        if p and self:IsZekrom(p) and safe(function() return p:IsDead() end) then
            self:DrawBody(p)
        end
    end
    if safe(function() return game:GetHUD():IsVisible() end) == false then return end
    local w,h = Isaac.GetScreenWidth(), Isaac.GetScreenHeight()
    local x,y = math.floor(w*.13)-8, math.floor(h*.23)-6
    for i = 0, count-1 do
        local p = Isaac.GetPlayer(i)
        local meter = self.energyMeters and self.energyMeters[i]
        if meter and p and self:IsZekrom(p) and not p:IsDead() then
            self:DrawEnergyMeter(meter, x, y, math.floor(w*.35))
            y = y + meter.rows*12 + 6
        end
    end
end

function mod:TrackBombs()
    if not self.bombBursts then self.bombBursts = {} end
    local frame = (Game() and Game():GetFrameCount()) or 0
    if frame % 5 ~= 0 then return end
    local needed = false
    local gameNow = Game()
    if gameNow then
        for i = 0, gameNow:GetNumPlayers() - 1 do
            local p = safe(function() return Isaac.GetPlayer(i) end)
            if p and safe(function() return p:HasCollectible(68) end) then needed = true; break end
        end
    end
    if not needed then return end
    for _, ent in ipairs(self:GetCachedRoomEntities()) do
        if ent and ent:Exists() and not ent:IsDead()
            and ent.Type == EntityType.ENTITY_BOMB then
            local variant = safe(function() return ent.Variant end)
            if variant == 7 or variant == 15 then
                self.bombBursts[GetPtrHash(ent)] = { pos = ent.Position, frame = frame }
            end
        end
    end
    for k, rec in pairs(self.bombBursts) do
        if frame - rec.frame > 60 then self.bombBursts[k] = nil end
    end
end

function mod:IsBombExplosionLaser(laser)
    if not laser then return false end
    if safe(function() return laser.SubType end) == LaserSubType.LASER_SUBTYPE_RING_FOLLOW_PARENT then
        return true
    end
    local spawner = safe(function() return laser.SpawnerEntity end)
    if not spawner then spawner = safe(function() return laser.Parent end) end
    local variant = safe(function() return laser.Variant end)
    if variant == LaserVariant.THICK_RED then return true end
    if spawner and safe(function() return spawner.Type end) == EntityType.ENTITY_BOMB then
        local bv = safe(function() return spawner.Variant end)
        if bv == 7 or bv == 15 then return true end
    end

    -- Bomb explosion lasers can be spawned with the player as spawner, so
    -- also recognize them by the bomb entity / its recent position.
    local frame = (Game() and Game():GetFrameCount()) or 0
    local lpos = safe(function() return laser.Position end)
    for _, rec in pairs(self.bombBursts or {}) do
        if lpos and frame - rec.frame <= 60 and (lpos - rec.pos):Length() <= 120 then
            return true
        end
    end
    for _, ent in ipairs(self:GetCachedRoomEntities()) do
        if ent and ent:Exists() and not ent:IsDead()
            and ent.Type == EntityType.ENTITY_BOMB then
            local bv = safe(function() return ent.Variant end)
            if (bv == 7 or bv == 15) and lpos
                and (lpos - ent.Position):Length() <= 120 then
                return true
            end
        end
    end
    return false
end

function mod:OnPostFireTechLaser(laser)
    if self:EndingGuardActive() then return end
    if not laser or self:IsBombExplosionLaser(laser) then return end
    local spawner = safe(function() return laser.SpawnerEntity end)
    local player = spawner and safe(function() return spawner:ToPlayer() end)
    if not player or not self:IsZekrom(player) then return end
    if safe(function() return player:HasCollectible(68) end) == true
        and not self:HasClawOverride(player) then
        -- Hide before the first render, then remove immediately.
        safe(function() laser.Visible = false end)
        safe(function() laser.CollisionDamage = 0 end)
        safe(function() laser:GetSprite().Visible = false end)
        safe(function() laser:SetColor(Color(0, 0, 0, 0), 0, 99999, true, false) end)
        safe(function() laser:Remove() end)
    end
end

function mod:OnPreLaserCollision(laser, collider)
    if self:EndingGuardActive() then return nil end
    if not laser or self:IsBombExplosionLaser(laser) then return nil end
    local spawner = safe(function() return laser.SpawnerEntity end)
    local player = spawner and safe(function() return spawner:ToPlayer() end)
    if not player or not self:IsZekrom(player) then return nil end
    if safe(function() return player:HasCollectible(68) end) == true
        and not self:HasClawOverride(player) then
        -- Cancel Technology's laser before its damage is applied.
        return true
    end
    return nil
end

function mod:OnLaserInit(laser)
    if self:EndingGuardActive() then return end
    if not laser or self:IsBombExplosionLaser(laser) then return end
    local spawner = safe(function() return laser.SpawnerEntity end)
    local player = spawner and safe(function() return spawner:ToPlayer() end)
    if not player or not self:IsZekrom(player) then return end

    -- Technology's regular laser is replaced by the claw attack.
    if safe(function() return player:HasCollectible(68) end) == true
        and not self:HasClawOverride(player) then
        safe(function() laser.Visible = false end)
        safe(function() laser.CollisionDamage = 0 end)
        safe(function() laser:GetSprite().Visible = false end)
        safe(function() laser:SetColor(Color(0, 0, 0, 0), 0, 99999, true, false) end)
        safe(function() laser:Remove() end)
        return
    end

    -- Tractor Beam's aiming laser is now rendered normally: the claw no longer
    -- pretends to use the tractor pull, but hiding the beam looked broken, so
    -- it is left visible and damage-free.

    if not safe(function() return player:HasCollectible(ID_BRIMSTONE) end) then return end

    local blue = Color(0.65, 0.35, 1.0, 1.0)
    safe(function() laser:SetColor(blue, 99999, 1, true) end)
    safe(function() laser:SetColor(blue, 0, 99999, true, false) end)
end

function mod:OnLaserUpdate(laser)
    if self:EndingGuardActive() then return end
    if not laser or self:IsBombExplosionLaser(laser) then return end
    local spawner = safe(function() return laser.SpawnerEntity end)
    local player = spawner and safe(function() return spawner:ToPlayer() end)
    if not player or not self:IsZekrom(player) then return end
    local ring=safe(function() return laser:IsCircleLaser() end)
    if laser.Variant~=LaserVariant.TRACTOR_BEAM and (laser.FrameCount<3 or not ring) then
        self:MouthShot(player)
    end
    if safe(function() return player:HasCollectible(68) end) == true
        and not self:HasClawOverride(player) then
        safe(function() laser:Remove() end)
        return
    end
    if not safe(function() return player:HasCollectible(397) end) then return end
    if safe(function() return laser.Variant end) ~= LaserVariant.TRACTOR_BEAM then return end
    -- Rendered normally now; only stop it from dealing damage. The claw owns
    -- the actual attack, so the beam is a pure aiming guide again.
    safe(function() laser.CollisionDamage = 0 end)
end

-- ============================================================ PERF instrumentation (perf agent)
-- 测量构建专用。PERF_ENABLED=false（发布默认）时不注册任何回调、不包裹任何方法，
-- 对玩法零影响；true 时只做计时与计数，不改变任何判定、伤害或生成逻辑。
-- 计时源：REPENTOGON Isaac.GetNanoTime()（纳秒）。输出 [PERF] 行到 log.txt。
-- 解析：python tools\perf_report.py；协议：PERF_MEASURE_PROTOCOL.md。
-- 2026-12-07: 临时置 true 采集一轮正式游玩数据；采完请用 tools\perf_switch.ps1 -Off -Sync 关掉。
local PERF_ENABLED = true

local PERF = { armed = true, dead = false }
do
    local gnt = Isaac.GetNanoTime
    if (not PERF_ENABLED) or type(gnt) ~= "function" then
        PERF.dead = true
        if PERF_ENABLED then
            safe(function() Isaac.DebugString("[PERF] disabled: Isaac.GetNanoTime unavailable") end)
        end
    end
    if PERF_ENABLED and not PERF.dead then
        local RING = 600          -- frame samples kept for percentiles (10 s @60fps)
        local FLUSH_EVERY = 300   -- emit one summary line every 5 s @60fps
        -- 16 instead of 10: ranking purely by total time drops functions whose
        -- cost is a rare spike, which is exactly the failure mode we chase.
        local TOPN = 16
        -- Printed even when they do not make the top-N list.
        local FOCUS = { "UpdateKnifeDots", "MeleeHitVolley", "MeleeHit",
            "UpdateNormalClaw", "UpdateMomKnifeClaw", "UpdateLingeringClaws",
            "RollClawProcs", "ApplyClawProcs", "SpawnOnHitTear",
            "FinalizeVolleyDeadEye", "FireFamiliarClaws", "DoSwing" }
        -- Gauges that explain a heavy tail: how many knife dots / lingering
        -- zones are alive at the same time. Two # reads per update frame.
        local gaugeDotsMax, gaugeLingerMax = 0, 0
        local gaugeDotsSum, gaugeLingerSum, gaugeFrames = 0, 0, 0
        -- Peak number of valid claw targets, sampled where the cache is rebuilt.
        local gaugeTgtMax, gaugeRoomMax = 0, 0
        -- Per-frame attribution. A 5 s bucket only tells us which function had
        -- the worst single call somewhere in that window; when a frame stalls
        -- for 150 ms we need to know what it was doing *in that frame*.
        -- Costs one hash write per measured call plus a 3-way pick per frame.
        local SLOW_NS = 40000000  -- a logic tick over 40 ms is a felt hitch
        local frameDur, frameNames = {}, {}
        local slowFrames = 0
        local lastUpdDelta = 0
        -- Wall-clock vs CPU-clock. Isaac.GetNanoTime() is wall time, so any
        -- moment the OS deschedules the process (background streaming, a
        -- video player, another game) is indistinguishable from slow Lua code.
        -- os.clock() is process CPU time, so `wall - cpu` isolates that out:
        -- a 15 ms "mod spike" with 0.3 ms of CPU burned was not our work.
        local clockProbe = type(os.clock) == "function" and os.clock or nil
        local prevCpu, lastCpuDelta = nil, 0
        local cpuSum, cpuMax, cpuFrames, stallFrames = 0, 0, 0, 0
        local updRing, rndRing = {}, {}
        local updN, updI, rndN, rndI = 0, 0, 0, 0
        local buckets, stack = {}, {}
        local depth, frames = 0, 0
        local lastUpd, lastRnd = nil, nil
        local gcPrev, allocSum, allocSpikes = nil, 0, 0
        local startedNs = gnt()
        local orphans = 0         -- end probes that fired without a matching start
        -- collectgarbage may be absent in a restricted sandbox: fall back to
        -- "no GC metrics" rather than erroring inside the flush.
        local gcProbe = type(collectgarbage) == "function" and collectgarbage or nil

        local f9 = Keyboard and Keyboard.KEY_F9
        local f7 = Keyboard and Keyboard.KEY_F7
        local canToggle = (type(f9) == "number") and (type(Input.IsButtonTriggered) == "function")
        local canTag = (type(f7) == "number") and (type(Input.IsButtonTriggered) == "function")
        -- Scene tags: F7 cycles through these and immediately closes the current
        -- segment, so data from normal (unscripted) play still lands in buckets.
        local TAGS = { "idle", "combat", "crowd", "antigrav", "crosshair", "c531",
            "knife", "boss", "hunt" }
        local tagIdx = 1
        local curTag = TAGS[1]

        local function bucketFor(name)
            local b = buckets[name]
            if not b then
                b = { total = 0, selfNs = 0, calls = 0, maxNs = 0 }
                buckets[name] = b
            end
            return b
        end

        -- Stack based pairing so nested scopes report self time instead of
        -- double counting. Frames are reused to keep the probe allocation free.
        local function enter(name)
            depth = depth + 1
            local fr = stack[depth]
            if not fr then
                fr = { name = false, t0 = 0, child = 0 }
                stack[depth] = fr
            end
            fr.child = 0
            if not PERF.armed then
                fr.name = false
                fr.t0 = 0
                return
            end
            fr.name = name
            fr.t0 = gnt()
        end

        local function leave()
            if depth == 0 then return end
            local fr = stack[depth]
            depth = depth - 1
            if fr.name == false then return end
            local dur = gnt() - fr.t0
            if dur < 0 then dur = 0 end
            local b = bucketFor(fr.name)
            b.total = b.total + dur
            local selfDur = dur - fr.child
            if selfDur < 0 then selfDur = 0 end
            b.selfNs = b.selfNs + selfDur
            b.calls = b.calls + 1
            if dur > b.maxNs then b.maxNs = dur end
            -- Also accumulate into this frame's own attribution table.
            local cur = frameDur[fr.name]
            if cur then
                frameDur[fr.name] = cur + dur
            else
                frameDur[fr.name] = dur
                local fn = #frameNames + 1
                frameNames[fn] = fr.name
            end
            if depth > 0 then
                local parent = stack[depth]
                parent.child = parent.child + dur
            end
        end

        local function endPair()
            if depth == 0 then
                orphans = orphans + 1
                return
            end
            leave()
        end

        local function pushUpd(v)
            updI = updI + 1
            if updI > RING then updI = 1 end
            updRing[updI] = v
            if updN < RING then updN = updN + 1 end
        end

        local function pushRnd(v)
            rndI = rndI + 1
            if rndI > RING then rndI = 1 end
            rndRing[rndI] = v
            if rndN < RING then rndN = rndN + 1 end
        end

        local function statsOf(ring, n)
            if n <= 0 then return nil end
            local tmp = {}
            for i = 1, n do tmp[i] = ring[i] end
            table.sort(tmp)
            local sum = 0
            for i = 1, n do sum = sum + tmp[i] end
            local function pick(p)
                local idx = math.floor((n - 1) * p + 0.5) + 1
                if idx < 1 then idx = 1 elseif idx > n then idx = n end
                return tmp[idx]
            end
            return sum / n, pick(0.5), pick(0.99), tmp[n]
        end

        local function flush()
            if frames <= 0 then return end
            local parts = {}
            local ua, u50, u99, umax = statsOf(updRing, updN)
            local ra, _, rp99, rmax = statsOf(rndRing, rndN)
            parts[#parts + 1] = string.format("[PERF] flush tag=%s f=%d t=%.1f upd_n=%d",
                curTag, frames, (gnt() - startedNs) / 1e9, updN)
            if ua then
                parts[#parts + 1] = string.format(
                    "upd_avg=%.3f upd_p50=%.3f upd_p99=%.3f upd_max=%.3f",
                    ua / 1e6, u50 / 1e6, u99 / 1e6, umax / 1e6)
            end
            if ra then
                parts[#parts + 1] = string.format("rnd_avg=%.3f rnd_p99=%.3f rnd_max=%.3f",
                    ra / 1e6, rp99 / 1e6, rmax / 1e6)
            end
            local modB = buckets.postupdate
            if modB then
                parts[#parts + 1] = string.format("mod_avg=%.3f mod_max=%.3f",
                    modB.total / frames / 1e6, modB.maxNs / 1e6)
            end
            local gcNow = -1
            if gcProbe then gcNow = gcProbe("count") end
            parts[#parts + 1] = string.format("gc=%.1f alloc=%.2f spike=%d",
                gcNow, allocSum / frames, allocSpikes)
            local ents = safe(function() return #Isaac.GetRoomEntities() end) or -1
            local stage = safe(function() return Game():GetLevel():GetStage() end) or -1
            local rtype = safe(function() return Game():GetRoom():GetType() end) or -1
            parts[#parts + 1] = string.format("ents=%d stage=%d rtype=%d orphan=%d",
                ents, stage, rtype, orphans)
            -- Gauges: how many dots/zones are alive and how much of the room
            -- scan is wasted. dots_max/linger_max are the peaks inside this
            -- bucket; tgt_max/room_max are the peak valid-target and room
            -- entity counts seen while the claw-target cache was rebuilt.
            parts[#parts + 1] = string.format(
                "dots_max=%d dots_avg=%.2f linger_max=%d linger_avg=%.2f tgt_max=%d room_max=%d slow=%d",
                gaugeDotsMax,
                gaugeFrames > 0 and (gaugeDotsSum / gaugeFrames) or 0,
                gaugeLingerMax,
                gaugeFrames > 0 and (gaugeLingerSum / gaugeFrames) or 0,
                gaugeTgtMax, gaugeRoomMax, slowFrames)
            -- cpu_avg vs upd_avg separates "our Lua burned CPU" from
            -- "the process was not on a core". stall = ticks where wall time
            -- exceeded CPU time by more than 5 ms.
            parts[#parts + 1] = string.format("cpu_avg=%.3f cpu_max=%.3f stall=%d",
                cpuFrames > 0 and (cpuSum / cpuFrames / 1e6) or 0,
                cpuMax / 1e6, stallFrames)
            local list = {}
            for name, b in pairs(buckets) do
                if name ~= "postupdate" and b.calls > 0 then
                    list[#list + 1] = { name = name, b = b }
                end
            end
            table.sort(list, function(x, y) return x.b.total > y.b.total end)
            local shown = math.min(#list, TOPN)
            local shownSet = {}
            for i = 1, shown do
                local it = list[i]
                shownSet[it.name] = true
                parts[#parts + 1] = string.format("| %s tot=%.3f self=%.3f n=%.2f max=%.3f", it.name,
                    it.b.total / frames / 1e6, it.b.selfNs / frames / 1e6,
                    it.b.calls / frames, it.b.maxNs / 1e6)
            end
            -- Functions we care about even when they rank below the top-N cut:
            -- a rare spike has a tiny total, so ranking alone would hide it.
            for i = 1, #FOCUS do
                local name = FOCUS[i]
                local b = buckets[name]
                if b and b.calls > 0 and not shownSet[name] then
                    parts[#parts + 1] = string.format("| %s tot=%.3f self=%.3f n=%.2f max=%.3f", name,
                        b.total / frames / 1e6, b.selfNs / frames / 1e6,
                        b.calls / frames, b.maxNs / 1e6)
                end
            end
            Isaac.DebugString(table.concat(parts, " "))
            buckets = {}
            frames = 0
            updN, updI, rndN, rndI = 0, 0, 0, 0
            allocSum, allocSpikes = 0, 0
            gaugeDotsMax, gaugeLingerMax = 0, 0
            gaugeDotsSum, gaugeLingerSum, gaugeFrames = 0, 0, 0
            gaugeTgtMax, gaugeRoomMax = 0, 0
            slowFrames = 0
            prevCpu, lastCpuDelta = nil, 0
            cpuSum, cpuMax, cpuFrames, stallFrames = 0, 0, 0, 0
            gcPrev = nil
            if gcProbe then gcPrev = gcProbe("count") end
        end

        local function setArmed(on)
            PERF.armed = on
            buckets = {}
            frames = 0
            updN, updI, rndN, rndI = 0, 0, 0, 0
            allocSum, allocSpikes = 0, 0
            lastUpd, lastRnd = nil, nil
            gaugeDotsMax, gaugeLingerMax = 0, 0
            gaugeDotsSum, gaugeLingerSum, gaugeFrames = 0, 0, 0
            gaugeTgtMax, gaugeRoomMax = 0, 0
            slowFrames = 0
            prevCpu, lastCpuDelta = nil, 0
            cpuSum, cpuMax, cpuFrames, stallFrames = 0, 0, 0, 0
            gcPrev = nil
            if gcProbe then gcPrev = gcProbe("count") end
            safe(function()
                Isaac.DebugString(string.format("[PERF] arm=%d tag=%s t=%.1f",
                    on and 1 or 0, curTag, (gnt() - startedNs) / 1e9))
            end)
        end


        -- 埋点自身出任何 Lua 错误都必须立刻闭嘴，不能影响游戏：一次错误即永久停用。
        local function reportError(where)
            if PERF.dead then return end
            PERF.dead = true
            depth = 0
            safe(function()
                Isaac.DebugString("[PERF] profiler error in " .. tostring(where)
                    .. "; instrumentation disabled")
            end)
        end

        -- F7：先结算当前段（保证切换前那段数据不丢），再切下一个场景标签。
        local function nextTag()
            if PERF.armed and frames > 0 then
                local ok = pcall(flush)
                if not ok then reportError("flush-tag") end
            end
            tagIdx = tagIdx % #TAGS + 1
            curTag = TAGS[tagIdx]
            safe(function()
                Isaac.DebugString(string.format("[PERF] tag=%s t=%.1f",
                    curTag, (gnt() - startedNs) / 1e9))
            end)
        end

        local function onUpdateStart()
            if PERF.dead then return end
            -- 每帧都要查：IsButtonTriggered 只在按下那一帧为真，隔帧轮询会漏按。
            if canToggle then
                if canTag and Input.IsButtonTriggered(f7, 0) then
                    nextTag()
                end
                if Input.IsButtonTriggered(f9, 0) then
                    setArmed(not PERF.armed)
                end
            end
            if not PERF.armed then return end
            if depth ~= 0 then
                -- self-heal a leaked scope, and drop the half-filled frame
                -- attribution that the leak would otherwise carry over.
                depth = 0
                for i = #frameNames, 1, -1 do
                    frameDur[frameNames[i]] = nil
                    frameNames[i] = nil
                end
            end
            local t = gnt()
            if lastUpd then
                local d = t - lastUpd
                if d > 0 and d < 200000000 then
                    pushUpd(d)
                    lastUpdDelta = d
                end
            end
            lastUpd = t
            if clockProbe then
                local c = clockProbe()
                if prevCpu then
                    local dc = (c - prevCpu) * 1e9
                    if dc >= 0 and dc < 2e9 then
                        lastCpuDelta = dc
                        cpuSum = cpuSum + dc
                        cpuFrames = cpuFrames + 1
                        if dc > cpuMax then cpuMax = dc end
                        -- Wall time far above CPU time means we were not on a
                        -- core for that part of the tick.
                        if lastUpdDelta - dc > 5000000 then
                            stallFrames = stallFrames + 1
                        end
                    end
                end
                prevCpu = c
            end
            if gcProbe then
                local kb = gcProbe("count")
                if gcPrev then
                    local dd = kb - gcPrev
                    allocSum = allocSum + dd
                    if dd > 64 then allocSpikes = allocSpikes + 1 end
                end
                gcPrev = kb
            end
            frames = frames + 1
            -- Gauge sampling: # on a plain array is O(1); this runs twice a
            -- frame and is what tells us whether dots/zones pile up.
            local kd = mod.knifeDots
            local nd = (kd and #kd) or 0
            if nd > gaugeDotsMax then gaugeDotsMax = nd end
            gaugeDotsSum = gaugeDotsSum + nd
            local lc = mod.lingeringClaws
            local nl = (lc and #lc) or 0
            if nl > gaugeLingerMax then gaugeLingerMax = nl end
            gaugeLingerSum = gaugeLingerSum + nl
            gaugeFrames = gaugeFrames + 1
            local tc = mod.clawTargetCount
            if tc and tc > gaugeTgtMax then gaugeTgtMax = tc end
            local rc = mod.roomEntityCount
            if rc and rc > gaugeRoomMax then gaugeRoomMax = rc end
            enter("postupdate")
        end

        local function onUpdateEnd()
            if PERF.dead or depth == 0 then return end
            leave()
            -- Frame attribution: emit one line per stalled frame naming the
            -- functions that owned it. The gate is the WALL interval between
            -- ticks, not the instrumented callback span: a 186 ms stall caused
            -- by the OS descheduling us must still be recorded (with cb≈0 as
            -- proof it was not ours). `postupdate` is the callback total.
            if PERF.armed and #frameNames > 0 then
                local total = frameDur.postupdate or 0
                if lastUpdDelta > SLOW_NS then
                    local n1, d1, n2, d2, n3, d3 = false, 0, false, 0, false, 0
                    for i = 1, #frameNames do
                        local name = frameNames[i]
                        if name ~= "postupdate" then
                            local v = frameDur[name]
                            if v > d1 then
                                n3, d3, n2, d2, n1, d1 = n2, d2, n1, d1, name, v
                            elseif v > d2 then
                                n3, d3, n2, d2 = n2, d2, name, v
                            elseif v > d3 then
                                n3, d3 = name, v
                            end
                        end
                    end
                    slowFrames = slowFrames + 1
                    local txt = {}
                    if n1 then txt[#txt + 1] = string.format("%s=%.1f", n1, d1 / 1e6) end
                    if n2 then txt[#txt + 1] = string.format("%s=%.1f", n2, d2 / 1e6) end
                    if n3 then txt[#txt + 1] = string.format("%s=%.1f", n3, d3 / 1e6) end
                    local line = string.format(
                        "[PERF] slow tag=%s t=%.1f frame=%.1f cpu=%.1f cb=%.1f wait=%.1f parts=%s",
                        curTag, (gnt() - startedNs) / 1e9, lastUpdDelta / 1e6,
                        lastCpuDelta / 1e6, total / 1e6,
                        (lastUpdDelta - lastCpuDelta) / 1e6, table.concat(txt, ","))
                    safe(function() Isaac.DebugString(line) end)
                end
                for i = #frameNames, 1, -1 do
                    frameDur[frameNames[i]] = nil
                    frameNames[i] = nil
                end
            end
            if PERF.armed and frames > 0 and (frames % FLUSH_EVERY) == 0 then
                local ok = pcall(flush)
                if not ok then reportError("flush") end
            end
        end

        local function onRenderStart()
            if PERF.dead or not PERF.armed then return end
            local t = gnt()
            if lastRnd then
                local d = t - lastRnd
                if d > 0 and d < 200000000 then pushRnd(d) end
            end
            lastRnd = t
            enter("postrender")
        end

        PERF.startPostUpdate = onUpdateStart
        PERF.endPostUpdate = onUpdateEnd
        PERF.startPostRender = onRenderStart
        PERF.startPlayerRender = function() if not PERF.dead then enter("playrender") end end
        PERF.startTakeDmg = function() if not PERF.dead then enter("takedmg") end end
        PERF.startKill = function() if not PERF.dead then enter("kill") end end
        PERF.startEval = function() if not PERF.dead then enter("evalcache") end end
        -- An end probe without a matching start means the registration-order
        -- assumption broke; count it instead of silently mis-attributing time.
        PERF.endPostRender = function() endPair() end
        PERF.endPlayerRender = function() endPair() end
        PERF.endTakeDmg = function() endPair() end
        PERF.endKill = function() endPair() end
        PERF.endEval = function() endPair() end

        -- Wrap hot methods so the per-frame summary attributes time to a
        -- function instead of the whole MC_POST_UPDATE blob. Wrappers only
        -- measure; arguments and return values pass through untouched.
        local wrapped = {
            "UpdateRoomClear", "UpdateFamiliarClaws", "UpdateLingeringClaws",
            "UpdateJacobWaves", "TrackBombs", "UpdateMawCharge", "UpdateMomKnifeState",
            "UpdateBoltRoom", "UpdateCurseEye", "UpdateChocolateMilk", "UpdateNormalClaw",
            "UpdateMomKnifeClaw", "UpdateKnifeVolleys", "UpdateKnifeDots", "MeleeHitVolley",
            "MeleeHit", "DestroyHostileTears", "ApplyClawProcAggregate",
            "CheckBatteryBumPayout", "ConvertChargeOverflow", "EnsureFlight", "DrawBody",
            -- 0.7.29 additions (on-hit proc tears / Milk / Lung cover)
            "RollClawProcs", "ApplyClawProcs", "SpawnOnHitTear",
            "HasMilkFire", "IsLungCoveredByClaw",
        }
        for i = 1, #wrapped do
            local name = wrapped[i]
            local fn = mod[name]
            if type(fn) == "function" then
                mod[name] = function(selfObj, ...)
                    enter(name)
                    local a, b, c, d, e, f = fn(selfObj, ...)
                    leave()
                    return a, b, c, d, e, f
                end
            end
        end

        -- Start probes must be registered before this mod's own callbacks; the
        -- matching end probes are registered at the very end of the file.
        mod:AddCallback(ModCallbacks.MC_POST_UPDATE, PERF.startPostUpdate)
        mod:AddCallback(ModCallbacks.MC_POST_RENDER, PERF.startPostRender)
        mod:AddCallback(ModCallbacks.MC_POST_PLAYER_RENDER, PERF.startPlayerRender)
        mod:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, PERF.startTakeDmg)
        mod:AddCallback(ModCallbacks.MC_POST_ENTITY_KILL, PERF.startKill)
        mod:AddCallback(ModCallbacks.MC_EVALUATE_CACHE, PERF.startEval)

        -- 启动握手行：进游戏后 log.txt 里应能看到这一行，用来确认埋点已生效。
        safe(function()
            Isaac.DebugString("[PERF] boot keys=F7tag F9arm tags=" .. table.concat(TAGS, ","))
        end)
    end
end

-- ============================================================ EID compatibility
-- The tables below are generated from EID_翻译表格.xlsx by tools/make_eid_lua.py.
-- Every worksheet row carrying a handling value and text is registered:
-- collectibles, trinkets and the character info shown in the Item Reminder.
-- Do not edit by hand; edit EID_翻译表格.xlsx and regenerate.

-- Collectible descriptions (ID column numbers).
local EID_Zekrom_Descriptions = {
    [3] = { h = "rep", t = "{{Player}} 被黑龙爪击覆盖" },
    [5] = { h = "add", t = "{{Player}} 被黑龙爪击覆盖，但属性加成保留" },
    [12] = { h = "add", t = "{{Player}} 体型会影响黑龙的{{Damage}} 攻击修正" },
    [20] = { h = "rep", t = "{{Player}} 对黑龙没有效果" },
    [38] = { h = "add", t = "{{Player}} 黑龙会释放一圈爪击" },
    [48] = { h = "rep", t = "{{Player}} 对黑龙没有效果" },
    [52] = { h = "add", t = "{{Player}} 覆盖黑龙爪击" },
    [60] = { h = "rep", t = "{{Player}} 对黑龙没有效果" },
    [63] = { h = "add", t = "{{Player}} 电能上限+4" },
    [68] = { h = "add", t = "{{Player}} 激光被爪击取代#爪击击碎敌方泪弹时伤害翻倍。" },
    [71] = { h = "add", t = "{{Player}} 体型会影响黑龙的{{Damage}} 攻击修正" },
    [77] = { h = "add", t = "{{Player}} 黑龙在无敌期间可以释放爪击" },
    [82] = { h = "rep", t = "↑ {{Speed}} 移速+0.3" },
    [93] = { h = "add", t = "{{Player}} 黑龙在无敌期间可以释放爪击" },
    [114] = { h = "rep", t = "{{Player}} 爪击会持续造成普通爪击的50%伤害，共计5次" },
    [115] = { h = "rep", t = "↑ {{Tears}} 射速+0.5" },
    [116] = { h = "add", t = "{{Player}} 电能上限+4" },
    [118] = { h = "add", t = "{{Player}} 爪击被硫磺火覆盖" },
    [132] = { h = "rep", t = "{{Player}} 被黑龙爪击覆盖" },
    [149] = { h = "rep", t = "{{Player}} {{Damage}} 攻击力加成由 +40 降为 +2#移除 {{Tears}} 射速惩罚。#{{Warning}} 爪击命中会引发爆炸。" },
    [159] = { h = "rep", t = "{{Player}} 对黑龙没有效果" },
    [168] = { h = "add", t = "{{Player}} 覆盖黑龙爪击" },
    [213] = { h = "rep", t = "{{Player}} 爪击可摧毁敌方泪弹。" },
    [221] = { h = "rep", t = "{{Player}} 被黑龙爪击覆盖" },
    [222] = { h = "add", t = "{{Player}} 爪击会在原地留下持续一段时间的伤害区域。" },
    [229] = { h = "rep", t = "{{Player}} 被黑龙爪击覆盖" },
    [261] = { h = "add", t = "{{Player}} ↑ {{Damage}} 爪击造成3x伤害" },
    [298] = { h = "add", t = "{{Player}} 黑龙在无敌期间可以释放爪击" },
    [299] = { h = "add", t = "{{Player}} 黑龙在无敌期间可以释放爪击" },
    [316] = { h = "rep", t = "{{Player}} 爪击改为蓄力释放，蓄满后连续挥击。" },
    [319] = { h = "add", t = "{{Player}} 黑龙：爪击有概率追加一次该隐之眼攻击。" },
    [330] = { h = "rep", t = "{{Player}} 取消所有蓄力，爪击改为按射速连续释放。" },
    [331] = { h = "add", t = "{{Player}} 被黑龙爪击覆盖" },
    [336] = { h = "rep", t = "↓ {{Range}} 射程-1.5#↓ {{Shotspeed}} 弹速-0.4" },
    [395] = { h = "rep", t = "{{Player}} 持有期间电能不再提升 {{Shotspeed}} 弹速。" },
    [397] = { h = "rep", t = "{{Player}} 爪击会受牵引影响" },
    [490] = { h = "add", t = "{{Player}} 黑龙：拾取时立刻用现有电能为其充能。" },
    [494] = { h = "add", t = "{{Player}} 黑龙：提升{{Collectible1000}}交错闪电的效果" },
    [524] = { h = "rep", t = "{{Player}} 被黑龙爪击覆盖" },
    [531] = { h = "rep", t = "{{Player}} 爪击每 3 次额外喷出一颗泪弹；移除其 {{Tears}} 射速惩罚。" },
    [570] = { h = "rep", t = "{{Player}} 每次爪击随机获得一种颜色效果。#共 9 种，其中蓝色与紫色对爪击无效果。" },
    [579] = { h = "rep", t = "{{Player}} ↑ {{Damage}} 攻击力+3，被黑龙爪击覆盖，满血时可以释放剑气" },
    [585] = { h = "add", t = "{{Player}} 黑龙：拾取时立刻用现有电能为其充能。" },
    [603] = { h = "add", t = "{{Player}} 黑龙：提升电能上限。" },
    [619] = { h = "rep", t = "{{Player}} 电能上限与获取翻倍；主主动的额外充能条同样翻倍。" },
    [647] = { h = "add", t = "{{Player}} 黑龙：造成的伤害累积到一定值后转为电能。电能上限增加#每造成2点伤害，口袋Fusion Bolt额外恢复1点计时充能，溢出不转为电能" },
    [1000] = { h = "rep", t = "{{Player}} 向血量最高的敌人降下雷电，造成 {{Damage}} 8 倍伤害并施加虚弱。#每房间首次使用：改为对周围敌人释放电弧。" },
}

-- Trinket descriptions (ID column 饰品<id>).
local EID_Zekrom_Trinkets = {
    [100] = { h = "add", t = "黑龙：电能越高，{{Damage}} 攻击力与 {{Tears}} 射速越高。" },
    [180] = { h = "add", t = "黑龙：爪击可继承其额外攻击。" },
}

-- Character info shown in EID's Item Reminder (ID column 角色).
local EID_Zekrom_CharacterInfo = {
    name = "Zekrom",
    t = "以爪击代替泪弹的黑龙。#电能提升{{Tears}} 攻速、{{Damage}} 攻击、{{Shotspeed}} 弹速与{{Luck}} 幸运；#↑ 主动充满后电量转为储能。",
}

if ModCallbacks.MC_POST_MODS_LOADED then
    mod:AddCallback(ModCallbacks.MC_POST_MODS_LOADED, function()
        if not EID then return end
        local zType = safe(function() return Isaac.GetPlayerTypeByName(ZEKROM_NAME) end)
        if not zType or zType <= 0 then return end
        local portraitMarkup = ZEKROM_NAME
        if EID.addIcon then
            local okIcon = safe(function()
                local iconSpr = Sprite()
                iconSpr:Load("gfx/ui/zekrom_icon_eid.anm2", true)
                if not iconSpr:IsLoaded() then return false end
                EID:addIcon("ZekromPortrait", "Idle", 0, 16, 16, 0, 0, iconSpr)
                EID:addIcon("Player" .. tostring(zType), "Idle", 0, 16, 16, 0, 0, iconSpr)
                return true
            end)
            if okIcon then portraitMarkup = "{{ZekromPortrait}}" end
            mod:Log("EID: zekrom avatar icon registered=" .. tostring(okIcon))
        end
        local function eidText(row)
            -- The generic Player tag may resolve to a different co-op player.
            return (row.t:gsub("{{Player}}", portraitMarkup))
        end
        if EID.addCharacterInfo and EID_Zekrom_CharacterInfo then
            -- The Item Reminder already draws the character icon as the entry
            -- bullet, so the character text carries no avatar marker.
            local okChar = safe(function()
                EID:addCharacterInfo(zType, eidText(EID_Zekrom_CharacterInfo),
                    EID_Zekrom_CharacterInfo.name)
                return true
            end)
            mod:Log("EID: character info registered=" .. tostring(okChar))
        end
        if not EID.addDescriptionModifier then return end
        local registered = 0
        local total = 0
        local function register(variant, rows)
            for id, row in pairs(rows) do
                total = total + 1
                local description = eidText(row)
                local ok = safe(function()
                    -- Include the variant in the modifier name: collectibles and
                    -- trinkets can share an id (e.g. 100 and 180).
                    EID:addDescriptionModifier(
                        "Zekrom_desc_" .. tostring(variant) .. "_" .. tostring(id),
                        function(desc)
                            if not desc then return false end
                            if desc.ObjType ~= EntityType.ENTITY_PICKUP
                                or desc.ObjVariant ~= variant
                                or desc.ObjSubType ~= id then
                                return false
                            end
                            return EID:PlayersHaveCharacter(zType) == true
                        end,
                        function(desc)
                            -- addDescriptionModifier expects the (possibly modified)
                            -- description object back; returning nil would wipe it.
                            if row.h == "rep" then
                                desc.Description = description
                            else
                                local base = desc.Description
                                if base == nil or base == "" then
                                    desc.Description = description
                                else
                                    desc.Description = base .. "#" .. description
                                end
                            end
                            return desc
                        end)
                    return true
                end)
                if ok then registered = registered + 1 end
            end
        end
        register(PickupVariant.PICKUP_COLLECTIBLE, EID_Zekrom_Descriptions)
        register(PickupVariant.PICKUP_TRINKET, EID_Zekrom_Trinkets)
        mod:Log("EID: registered " .. tostring(registered) .. "/"
            .. tostring(total) .. " Zekrom descriptions")
    end)
end
-- ============================================================ EID end

-- ============================================================ registration
if ModCallbacks.MC_POST_NIGHTMARE_SCENE_SHOW then
    mod:AddCallback(ModCallbacks.MC_POST_NIGHTMARE_SCENE_SHOW, function(a, b)
        local argDogma = nil
        if type(a) == "boolean" then argDogma = a end
        if type(b) == "boolean" then argDogma = b end
        local sceneDogma = safe(function() return NightmareScene.IsDogmaNightmare() end)
        local isDogma = false
        if type(sceneDogma) == "boolean" then
            isDogma = sceneDogma
        elseif argDogma ~= nil then
            isDogma = argDogma
        end
        local stage = safe(function() return Game():GetLevel():GetStage() end) or 0
        mod:Log("nightmare show arg1=" .. tostring(a) .. " arg2=" .. tostring(b)
            .. " dogma=" .. tostring(isDogma) .. " stage=" .. tostring(stage))
        -- Only the ending after the Beast dies may pause the mod on stage 13.
        -- The Dogma nightmare scene is also shown when sleeping in Home's bed
        -- and around the Dogma fight; that scene is not an ending and the run
        -- continues, so triggering the guard on isDogma froze the mod in Home.
        if stage ~= 13 then
            mod:Log("nightmare show ignored: not stage13")
        elseif mod.pendingNightmareEnding and not mod:EndingGuardActive() then
            mod.pendingNightmareEnding = nil
            mod.endingGuard = "scene"
            mod:Log("nightmare cutscene start: guard on")
        elseif isDogma then
            mod:Log("dream show is dogma without a Beast death: guard off")
        end
    end)
end
-- The nightmare scene keeps the engine's own sleeping portrait: the mod only
-- reacts to the scene (ending guard), it never swaps the portrait sprite.
if ModCallbacks.MC_POST_GAME_END then
    mod:AddCallback(ModCallbacks.MC_POST_GAME_END, function(_, isGameOver)
        if not isGameOver then
            mod.endingGuard = "ending"
            mod:Log("game ending: guard on")
        end
    end)
end
mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(_, continued) mod:OnGameStarted(continued) end)
mod:AddCallback(ModCallbacks.MC_PRE_GAME_EXIT, function(_, shouldSave) mod:OnPreGameExit(shouldSave) end)
mod:AddCallback(ModCallbacks.MC_POST_PLAYER_INIT, function(_, player) mod:OnPlayerInit(player) end)
-- REPENTOGON passes (CollectibleType Type, int Charge, boolean FirstTime,
-- int Slot, int VarData, EntityPlayer Player): the player is the LAST
-- argument here, unlike MC_PRE_ADD_TRINKET and most other callbacks. Binding
-- it first would hand IsZekrom() a raw collectible id and throw on every
-- pickup, which is exactly how c490/c585 silently stopped charging.
if ModCallbacks.MC_POST_ADD_COLLECTIBLE then
    mod:AddCallback(ModCallbacks.MC_POST_ADD_COLLECTIBLE,
        function(_, itemId, _charge, _firstTime, _slot, _varData, player)
            mod.batteryCount = {}
            mod.clawInventoryFrame = nil
            if player and mod:IsZekrom(player)
                and (itemId == 490 or itemId == 585) then
                mod.pendingOneShotCharge[cid(player)] = true
            end
        end)
end
if ModCallbacks.MC_POST_ADD_TRINKET then
    mod:AddCallback(ModCallbacks.MC_POST_ADD_TRINKET, function() mod.batteryCount = {} end)
end
for _, hook in ipairs({ "MC_POST_TRIGGER_COLLECTIBLE_REMOVED", "MC_POST_REMOVE_INNATE_TRINKET" }) do
    if ModCallbacks[hook] then
        mod:AddCallback(ModCallbacks[hook], function()
            mod.batteryCount = {}
            mod.clawInventoryFrame = nil
        end)
    end
end
if ModCallbacks.MC_PRE_TEAR_RENDER then
    mod:AddCallback(ModCallbacks.MC_PRE_TEAR_RENDER,function(_,e,o)
        return (safe(function() return mod:DrawStone(e,o,true) end))
    end,TearVariant.FETUS or 50)
end
if ModCallbacks.MC_PRE_FAMILIAR_RENDER then
    for _,variant in ipairs({FamiliarVariant.GUILLOTINE or 68,FamiliarVariant.SCISSORS or 78,FamiliarVariant.DECAP_ATTACK or 243}) do
        mod:AddCallback(ModCallbacks.MC_PRE_FAMILIAR_RENDER,function(_,e,o)
            return (safe(function() return mod:DrawStone(e,o,false) end))
        end,variant)
    end
end
if ModCallbacks.MC_POST_ENTITY_TAKE_DMG then
    mod:AddCallback(ModCallbacks.MC_POST_ENTITY_TAKE_DMG,function(_,e,amount,flags)
        local p=e:ToPlayer()
        if p and mod:IsZekrom(p) and amount>0 and (flags & DamageFlag.DAMAGE_FAKE)==0 then
            local k,t=cid(p),Game():GetFrameCount()
            mod.hurtStart[k],mod.hurtUntil[k]=t,t+7
        end
    end,EntityType.ENTITY_PLAYER)
end
if ModCallbacks.MC_POST_BOMB_INIT then
    mod:AddCallback(ModCallbacks.MC_POST_BOMB_INIT,function(_,b)
        if b.SpawnerEntity and b.Velocity:Length()>0.01 then mod:MouthShot(b.SpawnerEntity:ToPlayer()) end
    end)
end
mod:AddCallback(ModCallbacks.MC_PRE_PLAYER_UPDATE, function(_, player)
    if not mod:EndingGuardActive() and mod:IsZekrom(player) then
        local holdingItem = mod:IsHoldingAttackItem(player)
        player:GetData().zkHoldingClawFrame = holdingItem and Game():GetFrameCount() or nil
        mod:TrackHeldActive(player)
    end
    mod:OnPrePlayerUpdate(player)
end)
mod:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, function()
    mod.cacheFrame, mod.clawTargets = -1, nil
    for i=0,Game():GetNumPlayers()-1 do
        local p=Isaac.GetPlayer(i)
        if p and mod:IsZekrom(p) then
            local d=p:GetData()
            d.zkSwings = nil
            d.zkHits,d.zkPose,d.zkFire,d.zkHeld=nil,nil,nil,nil
            d.zkFireDir,d.zkLiftDir,d.zkDir,d.zkOpen=nil,nil,nil,nil
        end
    end
end)
mod:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL, function() mod:OnNewLevel() end)
mod:AddCallback(ModCallbacks.MC_PRE_ROOM_TRIGGER_CLEAR, function() mod:OnPreRoomTriggerClear() end)
mod:AddCallback(ModCallbacks.MC_POST_ROOM_TRIGGER_CLEAR, function() mod:OnPostRoomTriggerClear() end)
mod:AddCallback(ModCallbacks.MC_EVALUATE_CACHE, function(_, player, flag) mod:OnEvaluateCache(player, flag) end)
mod:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR, function(_, tear) mod:OnFireTear(tear) end)
mod:AddCallback(ModCallbacks.MC_POST_FIRE_KNIFE, function(_, knife) mod:OnFireKnife(knife) end)
mod:AddCallback(ModCallbacks.MC_POST_KNIFE_INIT, function(_, knife) mod:OnKnifeInitOrUpdate(knife) end)
mod:AddCallback(ModCallbacks.MC_POST_KNIFE_UPDATE, function(_, knife) mod:OnKnifeInitOrUpdate(knife) end)
mod:AddCallback(ModCallbacks.MC_POST_EFFECT_UPDATE, function(_, eff) mod:OnEffectUpdate(eff) end)
-- Sad Bombs ring: REPENTOGON's explosion-damage hook carries the bomb as
-- Source. Guarded because the callback only exists on REPENTOGON 1.1.2+.
if ModCallbacks.MC_PRE_BOMB_DAMAGE then
    mod:AddCallback(ModCallbacks.MC_PRE_BOMB_DAMAGE,
        function(_, pos, damage, radius, lineCheck, source)
            mod:OnBombDamage(pos, source)
        end)
end
mod:AddCallback(ModCallbacks.MC_USE_ITEM, function(_, itemId, rng, player, flags, slot, data) mod:OnUseItem(itemId, rng, player, flags, slot, data) end)
if ModCallbacks.MC_USE_CARD then
    mod:AddCallback(ModCallbacks.MC_USE_CARD, function(_, card, player) mod:OnUseCard(card, player) end)
end
mod:AddCallback(ModCallbacks.MC_POST_USE_ITEM, function(_, itemId, rng, player, flags, slot, data, discharge, remove) mod:OnPostUseItem(itemId, rng, player, flags, slot, data, discharge, remove) end)
if ModCallbacks.MC_POST_PICKUP_SHOP_PURCHASE then
    mod:AddCallback(ModCallbacks.MC_POST_PICKUP_SHOP_PURCHASE, mod.OnChargePurchase)
end
mod:AddCallback(ModCallbacks.MC_PRE_PICKUP_COLLISION, function(_, pickup, collider, low) return mod:OnPrePickupCollision(pickup, collider, low) end)
mod:AddCallback(ModCallbacks.MC_POST_ENTITY_KILL, function(_, ent) mod:OnEntityKill(ent) end)
if ModCallbacks.MC_POST_ENTITY_TAKE_DMG then
    mod:AddCallback(ModCallbacks.MC_POST_ENTITY_TAKE_DMG, mod.FinishPocketDamage)
end
mod:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, function(_, ent, amount, flags, source, countdown) return mod:OnEntityTakeDmg(ent, amount, flags, source, countdown) end)
mod:AddCallback(ModCallbacks.MC_POST_UPDATE, function() mod:OnPostUpdate() end)
mod:AddCallback(ModCallbacks.MC_POST_RENDER, function() mod:OnRenderHUD() end)
mod:AddCallback(ModCallbacks.MC_POST_PLAYER_RENDER, function(_, player, offset) mod:OnPlayerRender(player, offset) end)
if ModCallbacks.MC_POST_FIRE_TECH_LASER then
    mod:AddCallback(ModCallbacks.MC_POST_FIRE_TECH_LASER,
        function(_, laser) mod:OnPostFireTechLaser(laser) end)
end
if ModCallbacks.MC_PRE_LASER_COLLISION then
    mod:AddCallback(ModCallbacks.MC_PRE_LASER_COLLISION,
        function(_, laser, collider, low) return mod:OnPreLaserCollision(laser, collider) end)
end
mod:AddCallback(ModCallbacks.MC_POST_LASER_INIT, function(_, laser) mod:OnLaserInit(laser) end)
mod:AddCallback(ModCallbacks.MC_POST_LASER_UPDATE, function(_, laser) mod:OnLaserUpdate(laser) end)
if ModCallbacks.MC_PRE_PLAYER_ADD_COSTUME then
    mod:AddCallback(ModCallbacks.MC_PRE_PLAYER_ADD_COSTUME,
        function(_, itemConfig, player, stateOnly) return mod:OnPreAddCostume(itemConfig, player, stateOnly) end)
end
mod:AddCallback(ModCallbacks.MC_POST_PICKUP_UPDATE, function(_, pickup)
    local collected = pickup:GetData().zkCollected
    if collected and (pickup:GetSprite():IsFinished("Collect") or Game():GetFrameCount() - collected > 30) then
        pickup:Remove()
    end
end)
local batteryBum = SlotVariant and SlotVariant.BATTERY_BUM or 13
for callback, handler in pairs({
    MC_PRE_SLOT_COLLISION = mod.OnBatteryBumCollision,
    MC_POST_SLOT_COLLISION = mod.OnBatteryBumPaid,
    MC_PRE_SLOT_UPDATE = mod.BeforeBatteryBumUpdate,
    MC_POST_SLOT_UPDATE = mod.AfterBatteryBumUpdate,
}) do
    if ModCallbacks[callback] then mod:AddCallback(ModCallbacks[callback], handler, batteryBum) end
end
mod:AddCallback(ModCallbacks.MC_POST_EFFECT_INIT,
    function(_, effect) mod:OnPostEffectInit(effect) end)

mod:ResolveTypes()
mod:Log("init ok; player=" .. tostring(playerType) .. " bolt=" .. tostring(boltId)
    .. " swing=" .. tostring(swingVariant))

-- Exposed for the optional regression harness in tools/regression: it reads
-- mod.energy / GetClawBaseDamage to assert internal state without the game UI.
_G.ZEKROM_MOD = mod

-- ---------- PERF end probes (perf agent)
-- 必须注册在本 mod 所有同类回调之后：Isaac 按注册顺序触发同一 mod 的回调，
-- 因此 [start probe ... 本 mod 业务回调 ... end probe] 之间的区间只圈住本 mod。
if PERF_ENABLED and not PERF.dead then
    mod:AddCallback(ModCallbacks.MC_POST_UPDATE, PERF.endPostUpdate)
    mod:AddCallback(ModCallbacks.MC_POST_RENDER, PERF.endPostRender)
    mod:AddCallback(ModCallbacks.MC_POST_PLAYER_RENDER, PERF.endPlayerRender)
    mod:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, PERF.endTakeDmg)
    mod:AddCallback(ModCallbacks.MC_POST_ENTITY_KILL, PERF.endKill)
    mod:AddCallback(ModCallbacks.MC_EVALUATE_CACHE, PERF.endEval)
end
