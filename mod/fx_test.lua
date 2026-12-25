local src=assert(io.open("main.lua")):read("a")
assert(loadfile("main.lua"))
local function part(a,b)
 local i=assert(src:find(a,1,true))
 return src:sub(i,assert(src:find(b,i,true))-1)
end
mod={boltFirstUsed={},boltRoomIdx={},boltLadderActive={}}
function safe(fn,...) local ok,a=pcall(fn,...); if ok then return a end return nil end
function cid(p)return p.id end
function mod:Log() end
function mod:HasAntiGravity(p)return p.anti end
function Color(r,g,b,a,ro,go,bo)return {R=r,G=g,B=b,A=a,RO=ro,GO=go,BO=bo} end
function EntityRef(p)return p end
function GetPtrHash(e)return e.id end
local mt={}
mt.__index=mt
Vector=setmetatable({},{__call=function(_,x,y)return setmetatable({X=x,Y=y},mt)end})
function mt.__add(a,b)return Vector(a.X+b.X,a.Y+b.Y)end
function mt.__sub(a,b)return Vector(a.X-b.X,a.Y-b.Y)end
function mt.__mul(a,b)return Vector(a.X*b,a.Y*b)end
function mt:Length()return math.sqrt(self.X^2+self.Y^2)end
function mt:GetAngleDegrees()return math.deg(math.atan(self.Y,self.X))end
Vector.Zero=Vector(0,0)
local g={frame=0,room=1}
function Game()return g end
function g:GetLevel()return g end
function g:GetRoom()return g end
function g:GetRenderMode() return self.mode or 1 end
function g:IsMirrorWorld()return self.mirror == true end
function g:GetCurrentRoomIndex()return self.room end
function g:GetFrameCount()return self.frame end
function g:GetCenterPos()return Vector(100,100)end
local effects={}
EntityType={ENTITY_EFFECT=1000};EntityFlag={FLAG_FRIENDLY=1};ID_JACOBS_LADDER=494;swingVariant=1870001
Isaac={WorldToScreen=function(v)return v*.65 end}
function Isaac.Spawn(t,v,sub,pos,vel,owner)
 local e={Variant=v,Position=pos,FrameCount=0,Spawner=owner,Data={}}
 function e:GetData()return self.Data end
 function e:Render(pos)
  self.draws=self.draws or {}
  table.insert(self.draws,{p=pos,r=self.Rotation,s=self.Scale,c=self.Color})
 end
 function e:GetSprite()return self end
 function e:Play(name)self.anim=name end
 function e:GetAnimation()return self.anim end
 function e:IsFinished(name)return self.finish end
 function e:Remove()self.removed=true end
 effects[#effects+1]=e;return e
end
local function actor(id,x)
 local p={id=id,Position=Vector(x,0),Damage=10,HitPoints=1000,damage=0}
 function p:Exists()return true end
 function p:IsDead()return false end
 function p:IsActiveEnemy()return true end
 function p:IsVulnerableEnemy()return true end
 function p:HasEntityFlags()return self.friendly end
 function p:HasCollectible(i)return self.ladder end
 function p:TakeDamage(d)self.damage=self.damage+d end
 function p:SetWeaknessCountdown(n)self.weak=n end
 return p
end
local p,a,b,c=actor(1,0),actor(2,70),actor(3,160),actor(4,80)
c.friendly=true;a.HitPoints=2000
local room={a,b,c}
function mod:GetCachedRoomEntities()return room end
function Isaac.GetRoomEntities()return room end
assert(load(part('function mod:SpawnFlux','function mod:GetClawBaseDamage')..
 part('function mod:DrawClaws','-- True when the player is invincible')..
 part('local ARC_HOP_DAMAGE_MULT','function mod:OnUseCard')))()
mod:UseFusionBolt(p);assert(#effects==1 and effects[1].anim=='Corona' and a.damage==5 and b.damage==0)
mod:UseFusionBolt(p);assert(effects[2].anim=='Strike' and effects[2].Position==a.Position and a.damage==85 and b.damage==80 and a.weak==600)
mod:ChainLightning(p,a.Position);assert(effects[3].anim=='Link' and effects[3].Position.X==115 and b.damage==85)
g.room=2;mod:UseFusionBolt(p);assert(effects[#effects].anim=='Corona')
p.ladder=true;local n=#effects;local before=a.damage
mod:UseFusionBolt(p);assert(a.damage==before+30 and effects[n+1].anim=='Wave')
for i=1,151 do g.frame=i;mod:UpdateJacobWaves();assert(#effects==n+1+math.floor(i/15))end
assert(a.damage==before+130 and c.damage==0 and not next(mod.jacobWaves))
local function near(a,b)return math.abs(a-b)<1e-8 end
local origin=Vector(815,625)
local draws={}
p.data={}
function p:GetData() return self.data end
function g:GetType() return 1 end
function g:GetStage() return 2 end
function mod:EndingGuardActive() return false end
function mod:IsZekrom() return true end
function mod:IsMirrorWorld() return false end
function mod:DrawBody() draws[#draws+1]={body=true} end
function mod:RenderShield() end
mod.drawSprites={}
function Sprite()
 local spr={}
 function spr:Load(path) assert(path=="gfx/effects/zekrom_flux.anm2" or path=="gfx/effects/zekrom_flux_water.anm2") self.sheet=path end
 function spr:IsLoaded() return true end
 function spr:GetFilename() return "zekrom_flux.anm2" end
 function spr:SetFrame(name,frame) self.name,self.frame=name,frame end
 function spr:Render(pos)
  draws[#draws+1]={sprite=self,pos=pos,r=self.Rotation,scale=self.Scale,
                   alpha=self.Color.A,name=self.name,frame=self.frame}
 end
 return spr
end
assert(load(part('function mod:EnsureDrawSprite','function mod:FixCostumeGraphics')..
            part('function mod:OnPlayerRender','local GLOW_LAYER')))()
local function render(mode)
 g.mode=mode
 mod:OnPlayerRender(p,Vector(205,300))
end
local project=Isaac.WorldToScreen
local effectCount=#effects
for i=0,7 do
 local angle=i*45
 local r=math.rad(angle)
 local dir=Vector(math.cos(r),math.sin(r))
 for _,reach in ipairs({35,103,240}) do
  p.data.zkSwings=nil
  mod:SpawnSwing(p,dir,reach,origin)
  p.Position=origin+Vector(-15,4)
  for _,cam in ipairs({Vector.Zero,Vector(-440,-295),Vector(-817,-510)}) do
   Isaac.WorldToScreen=function(v) return v*.65+cam end
   draws={}
   for _,mode in ipairs({5,4,2,3}) do render(mode) end
   local bodyFlag,claw,tint=draws[1],draws[2],draws[3]
   assert(#draws==3 and bodyFlag.body and claw.name and tint.sprite==claw.sprite)
   assert(near(claw.pos.X,origin.X*.65+cam.X) and near(claw.pos.Y,origin.Y*.65+cam.Y))
   assert(near(tint.pos.X,claw.pos.X) and near(tint.pos.Y,claw.pos.Y))
   assert(near(claw.scale.X*96,(reach+25)*.65) and claw.scale.Y>0)
   assert(near((claw.r-angle-90+180)%360-180,0))
   -- The water copy is the same claw sprite drawn again in the same place with
   -- the same rotation, scale and frame; only the watery tint differs.
   assert(claw.sprite.sheet=="gfx/effects/zekrom_flux.anm2")
   assert(near(tint.scale.X,claw.scale.X) and near(tint.scale.Y,claw.scale.Y))
   assert(tint.scale.Y>0 and near((tint.r-angle-90+180)%360-180,0))
   assert(tint.frame==claw.frame and tint.name==claw.name)
   assert(near(tint.alpha,claw.alpha*.35))
   for _,mode in ipairs({0,1}) do
    draws={}
    render(mode)
    assert(#draws==2 and draws[1].body and draws[2].name=="Swing")
   end
  end
 end
end
Isaac.WorldToScreen=project
assert(#effects==effectCount)
p.Position=Vector.Zero
p.anti=true
mod:SpawnSwing(p,Vector(0,-1),103)
local start=g.frame
for tick=0,54 do
 g.frame=start+tick
 draws={}
 render(3)
 assert(#draws==(tick<7 and 5 or tick<54 and 3 or 1))
 if tick<54 then assert(draws[1].body and draws[2].name=="Suspend" and draws[2].frame==tick) end
end
assert(#p.data.zkSwings==0)
p.anti=false
g.frame=start
for _,e in ipairs(effects)do
 assert(e.CollisionDamage==0);mod:OnEffectUpdate(e);assert(not e.removed)
 e.finish=true;mod:OnEffectUpdate(e);assert(e.removed)
end
room={};mod:CastFusionBolt(p);assert(effects[#effects].Position.X==100)
print('Flux mock OK: cast, AoE, link, room reset, 11 pulses, friendly, claws, cleanup, empty room')

-- Exercise both post-use and held-item discharge paths through the shared refill.
assert(load("local boltId = 1000\n" ..
 part("local function getCharge", "function mod:GetBoltSlot") ..
 part("function mod:RechargeMainFromEnergy", "function mod:OnBatteryBumCollision")))()
local pocket = 2
local charge = {[0]=0, [pocket]=600}
local items = {[0]=123, [pocket]=1000}
local data = {}
local writes = 0
mod.energy = {[p.id]=4}
function p:GetData() return data end
function p:GetActiveItem(slot) return items[slot] end
function p:GetActiveCharge(slot) return charge[slot] end
function p:SetActiveCharge(value,slot) charge[slot]=value; writes=writes+1 end
function p:GetItemState() return items[pocket] end
function p:GetActiveItemSlot(item) return pocket end
function mod:IsZekrom(player) return player==p end
function mod:EndingGuardActive() return false end
function mod:GetEnergy(player) return self.energy[player.id] end
function mod:GetBaseMaxCharge(_,slot) return self:IsTimedActive(p,slot) and 600 or 6 end
function mod:IsTimedActive(_,slot) return items[slot]~=123 end
function mod:GetChargeUnit(player,slot) return self:IsTimedActive(player,slot) and 600 or 1 end
function mod:GetActiveTotalMax(player,slot) return self:GetBaseMaxCharge(player,slot) end
function mod:GetActiveTotal(player,slot) return player:GetActiveCharge(slot) end
function mod:QueueBulbRefresh() end

mod:OnPostUseItem(1000,nil,p,0,pocket,nil,true,false)
assert(data.zkActiveUse)
charge[pocket]=1
mod:FinishActiveRecharge(p)
assert(charge[pocket]==1 and mod:GetEnergy(p)==4 and writes==0 and not data.zkActiveUse)

charge[pocket]=600
mod:TrackHeldActive(p)
assert(data.zkHeldActive)
charge[pocket]=0
mod:FinishActiveRecharge(p)
assert(charge[pocket]==0 and mod:GetEnergy(p)==4 and writes==0 and not data.zkHeldActive)

charge[0]=6
mod:OnPostUseItem(123,nil,p,0,0,nil,true,false)
charge[0]=0
mod:FinishActiveRecharge(p)
assert(charge[0]==4 and mod:GetEnergy(p)==0 and writes==1)

items[pocket]=999
mod.energy[p.id]=2
mod:RechargeMainFromEnergy(p,pocket)
assert(charge[pocket]==600 and mod:GetEnergy(p)==1 and writes==2)
print('Energy mock OK: pocket Fusion Bolt cooldown, main and other pocket actives')

Direction={LEFT=0,UP=1,RIGHT=2,DOWN=3}
ButtonAction={ACTION_SHOOTLEFT=1,ACTION_SHOOTUP=2,ACTION_SHOOTRIGHT=3,ACTION_SHOOTDOWN=4}
local held={}
Input={IsActionPressed=function(action) return held[action] end}
function mt:Normalized() return self*(1/self:Length()) end
assert(load(part("local DIRECTION_VECTOR", "local function dirName") ..
 part("function mod:GetShootVector", "function mod:FireFamiliarClaws")))()
function p:GetFireDirection() error("movement/facing must not be read for claw aim") end
function p:HasCollectible(id) return id==397 and self.tractor end
local directions={{1},{1,2},{2},{2,3},{3},{3,4},{4},{4,1}}
local expected={{-1,0},{-1,-1},{0,-1},{1,-1},{1,0},{1,1},{0,1},{-1,1}}
for i,buttons in ipairs(directions) do
 held={}
 for _,button in ipairs(buttons) do held[button]=true end
 local want=Vector(expected[i][1],expected[i][2]):Normalized()
 local dir=mod:GetShootVector(p)
 assert(near(dir.X,want.X) and near(dir.Y,want.Y))
end
p.tractor=true
held={[ButtonAction.ACTION_SHOOTUP]=true}
assert(mod:GetShootVector(p).Y==-1)
held[ButtonAction.ACTION_SHOOTRIGHT]=true
local dir=mod:GetShootVector(p)
assert(dir.X==1 and dir.Y==0)
held={}
assert(mod:GetShootVector(p)==nil)
print("Aim mock OK: all eight directions, Tractor Beam and fixed render transforms")

-- Mirror aim feeds the same direction into both the hit and the swing.
mod.attackStart,mod.attackUntil,mod.attackLife={},{},{}
mod.attackDir,mod.attackAnim,mod.clawToggle={},{},{}
function mod:GetReach() return 103 end
local hitDir
function mod:MeleeHit(player,dir,reach) hitDir=dir; return true end
function mod:UpdateDeadEye() end
assert(load(part("local function dirName", "-- The only grid types the claw may break") ..
 part("function mod:DoSwing", "function mod:AddKnifeVolley")))()
for _,mirror in ipairs({false,true}) do
 g.mirror=mirror
 for _,tractor in ipairs({false,true}) do
  p.tractor=tractor
  for i,buttons in ipairs(directions) do
   held={}
   for _,button in ipairs(buttons) do held[button]=true end
   local x,y=expected[i][1],expected[i][2]
   if mirror then x=-x end
   if tractor and x~=0 then y=0 end
   local want=Vector(x,y):Normalized()
   local aim=mod:GetShootVector(p)
   assert(near(aim.X,want.X) and near(aim.Y,want.Y))
   mod:DoSwing(p,aim)
   assert(hitDir==aim)
   local horizontal=math.abs(x)>math.abs(y)
   local pose=horizontal and (x<0 and "Left" or "Right") or (y<0 and "Up" or "Down")
   assert(mod.attackDir[p.id]==pose)
   draws={}
   render(1)
   assert(near(draws[2].r,want:GetAngleDegrees()+90))
   p.data.zkSwings=nil
  end
 end
end
print("Mirror aim mock OK: hit direction, pose and effect share the room-space aim")

-- Giant form: ordinary animations drawn from the 2x HD atlas.
local xml=assert(io.open('resources/gfx/characters/zekrom_body_hd.anm2')):read('a')
local lengths={}
for k,v in xml:gmatch('<Animation Name="(.-)" FrameNum="(%d+)"') do lengths[k]=tonumber(v) end
local giantSprite={layers={}}
function giantSprite:Play(n)self.anim=n end
function giantSprite:SetFrame(n,f)self.anim=n;self.index=f end
function giantSprite:RenderLayer(id,pos)table.insert(self.layers,id)end
function giantSprite:Render(pos)table.insert(self.layers,-1)end
local paths={}
mod.drawSprites,mod.currentAnim={},{}
function mod:EnsureDrawSprite(key,path)self.drawSprites[key]=giantSprite;paths[key]=path or 'default';return true end
function mod:EnsureGlowLayer()end
function mod:Details()end
p.data={}
p.SpriteScale=Vector(1,1)
p.Velocity=Vector.Zero
function p:GetData()return self.data end
function p:GetEffects()return self end
function p:HasCollectibleEffect(id)return self.big and id==625 end
function p:GetSprite()return self end
function p:GetFilename()return 'player' end
function p:GetAnimation()return self.anim end
function p:GetFrame()return self.index end
function p:GetCurrentAnimationData()return self end
function p:GetLength()return 20 end
function p:IsDead()return self.dead end
mod.attackUntil={};mod.hurtUntil={}
assert(load(part("local RUNTIME_COSTUME_FIX","local playerType")..
part("function mod:Expression","function mod:DrawStone")..
part("local function motionPose","function mod:UpdateEnergyMeter")))()
local function draw(anim,index)
 p.anim,p.index=anim,index
 giantSprite.layers={}
 mod:DrawBody(p,true)
 return giantSprite.anim,giantSprite.index
end
local function verify(anim,index,want)
 p.anim,p.index=anim,index
 giantSprite.layers={}
 mod:DrawBody(p,true)
 assert(giantSprite.anim==want,tostring(giantSprite.anim)..' expected '..want)
 if lengths[giantSprite.anim] then
  assert(giantSprite.index>=0 and giantSprite.index<lengths[giantSprite.anim],tostring(giantSprite.index))
 end
end
g.frame=180;p.big=true;p.data.zkGiantT=nil
local a,i=draw('WalkDown',2)
assert(a=='WalkDown',tostring(a))
assert(paths['giant:'..p.id]=='gfx/characters/zekrom_body_hd.anm2',tostring(paths['giant:'..p.id]))
assert(i>=0 and i<lengths['WalkDown'])
assert(near(giantSprite.Scale.Y,2.5/2),tostring(giantSprite.Scale.Y))
for _,d in ipairs({'Up','Down','Left','Right'})do
 a,i=draw('Head'..d,0);assert(a=='Head'..d,tostring(a))
 for _,kind in ipairs({'Shoot','ShootB','Charge'})do
  mod.attackAnim[p.id]=kind;mod.attackUntil[p.id]=185;mod.attackDir[p.id]=d
  a,i=draw('WalkIdle',0);assert(a=='Head'..d..kind,tostring(a))
 end
 mod.attackUntil={}
end
p.dead=true;a,i=draw('Death',0);assert(a=='Death',tostring(a))
p.dead=false
p.big=false;p.data.zkGiantT=0
a,i=draw('WalkDown',1)
assert(a=='WalkDown',tostring(a))
assert(paths[p.id]=='default',tostring(paths[p.id]))
assert(near(giantSprite.Scale.Y,1),tostring(giantSprite.Scale.Y))
print('Giant sprite mock OK: HD atlas, ordinary animation set, 2.5x scale')

for _,big in ipairs({false,true}) do
 p.big=big
 for tick=0,39 do
  verify('Appear',tick,'WakeUp')
  assert(giantSprite.index==tick)
 end
 p.Velocity=Vector(2,0)
 verify('WalkRight',0,'WalkRight')
 verify('Appear',9,'WakeUp')
 verify('WalkRight',1,'WalkRight')
end
print('Entrance follows native frame 0..39 and releases on interruption')

-- EID: the generated tables register collectibles, trinkets and the character
-- info; the avatar marker is substituted and never leaks as {{Player}}.
ZEKROM_NAME='Zekrom'
EntityType.ENTITY_PICKUP=5
PickupVariant={PICKUP_COLLECTIBLE=100,PICKUP_TRINKET=350}
ModCallbacks={MC_POST_MODS_LOADED=1002}
Isaac.GetPlayerTypeByName=function(name)if name=='Zekrom' then return 41 end return -1 end
local eidCallbacks={}
function mod:AddCallback(id,fn) eidCallbacks[#eidCallbacks+1]={id=id,fn=fn} end
local eidIcons={}
local eidModifiers={}
local eidCharacter={}
local eidPlayers={41}
EID={}
function EID:addIcon(shortcut) eidIcons[#eidIcons+1]=shortcut end
function EID:addCharacterInfo(id,desc,name) eidCharacter[id]={name=name,desc=desc} end
function EID:addDescriptionModifier(name,cond,cb) eidModifiers[#eidModifiers+1]={name=name,cond=cond,cb=cb} end
function EID:PlayersHaveCharacter(id)
 for _,p in ipairs(eidPlayers) do if p==id then return true end end
 return false
end
function Sprite()
 return {Load=function(self,path)self.path=path end,IsLoaded=function()return true end}
end
assert(load(part('local EID_Zekrom_Descriptions = {','-- ============================================================ registration')))()
assert(#eidCallbacks==1 and eidCallbacks[1].id==ModCallbacks.MC_POST_MODS_LOADED)
eidCallbacks[1].fn()
assert(#eidIcons==2 and eidIcons[1]=='ZekromPortrait' and eidIcons[2]=='Player41',tostring(#eidIcons))
assert(#eidModifiers==49,tostring(#eidModifiers))
local byName={}
for _,m in ipairs(eidModifiers) do
 assert(byName[m.name]==nil,'duplicate '..m.name)
 byName[m.name]=m
end
local function desc(variant,id,text)
 return {ObjType=5,ObjVariant=variant,ObjSubType=id,Description=text}
end
local m3=byName['Zekrom_desc_100_3']
assert(m3 and m3.cond(desc(100,3,'orig')))
assert(m3.cb(desc(100,3,'orig')).Description=='{{ZekromPortrait}} 被黑龙爪击覆盖')
assert(not m3.cond(desc(350,3,'orig')) and not m3.cond(desc(100,4,'orig')))
local m5=byName['Zekrom_desc_100_5']
assert(m5.cb(desc(100,5,'orig')).Description=='orig#{{ZekromPortrait}} 被黑龙爪击覆盖，但属性加成保留')
local t100=byName['Zekrom_desc_350_100']
assert(t100 and t100.cond(desc(350,100,'')))
assert(t100.cb(desc(350,100,'old')).Description=='old#黑龙：电能越高，{{Damage}} 攻击力与 {{Tears}} 射速越高。')
assert(not t100.cond(desc(100,100,'')))
local t180=byName['Zekrom_desc_350_180']
assert(t180.cb(desc(350,180,'')).Description=='黑龙：爪击可继承其额外攻击。')
assert(byName['Zekrom_desc_100_494'].cb(desc(100,494,'')).Description:find('{{Collectible1000}}交错闪电',1,true))
assert(byName['Zekrom_desc_100_1000'].cb(desc(100,1000,'')).Description:find('向血量最高的敌人',1,true))
for _,m in ipairs(eidModifiers) do
 local v,id=m.name:match('Zekrom_desc_(%d+)_(%d+)$')
 v,id=tonumber(v),tonumber(id)
 assert(v and id)
 local out=m.cb(desc(v,id,'base'))
 assert(not out.Description:find('{{Player}}',1,true),m.name..': '..out.Description)
assert(not out.Description:find('{{ShotSpeed}}',1,true),m.name)
end
assert(eidCharacter[41] and eidCharacter[41].name=='Zekrom')
local cd=eidCharacter[41].desc
assert(cd:find('以爪击代替泪弹的黑龙。',1,true))
assert(cd:find('{{Tears}} 攻速',1,true),cd)
assert(not cd:find('{{ZekromPortrait}}',1,true),cd)
assert(not cd:find('^%s*a',1),cd)
eidPlayers={}
for _,m in ipairs(eidModifiers) do assert(not m.cond(desc(100,3,'')),m.name) end
eidPlayers={41}
print('EID mock OK: 47 collectibles, 2 trinkets, character info, avatar markup')

-- Charge pickups: replay actual collision handling and post-purchase accounting.
do
    PICKUP_BATTERY = 90
    PickupVariant.PICKUP_KEY = 30
    KeySubType = { KEY_CHARGED = 4 }
    EntityCollisionClass = { ENTCOLL_NONE = 0 }
    local code = part("function mod:AddEnergyRaw", "-- Base max charge") ..
        part("function mod:CanActiveAcceptCharge", "function mod:IsOneShotActive") ..
        part("function mod:AddChargeGain", "function mod:GrantRoomClearCharge") ..
        part("mod.batteryValues =", "function mod:ConvertChargeOverflow")
    assert(load(code))()
    local hero = {id=333, charge=0, keys=0, coins=9, cap=6}
    function hero:ToPlayer() return self end
    function hero:AddKeys(n) self.keys=self.keys+n end
    function hero:GetNumCoins() return self.coins end
    function hero:AddCoins(n) self.coins=self.coins+n end
    function hero:SetActiveCharge(n) self.charge=n end
    function mod:IsZekrom(who) return who==hero end
    function mod:EndingGuardActive() return false end
    function mod:GetMainActive(who) return who.cap>0 and 123 or 0 end
    function mod:GetActiveTotal(who) return who.charge end
    function mod:GetActiveTotalMax(who) return who.cap end
    function mod:GetEnergyCap() return 48 end
    function mod:GetEnergy(who) return self.energy[who.id] or 0 end
    function mod:HasBirthright(who) return who.birthright end
    function mod:GetChargeUnit() return 1 end
    function mod:QueueBulbRefresh() end
    local function pickup(variant, subtype, shop)
        local drop={Variant=variant, SubType=subtype, Price=5, Wait=0, data={}, EntityCollisionClass=4}
        function drop:GetData() return self.data end
        function drop:GetSprite() return self end
        function drop:IsPlaying() return self.playing end
        function drop:IsFinished() return false end
        function drop:IsShopItem() return shop==true end
        function drop:PlayPickupSound() end
        function drop:Play() self.playing=true end
        return drop
    end
    for subtype,value in ipairs({6,2,24,6}) do
        hero.charge=5
        mod.energy[hero.id]=0
        local drop=pickup(90,subtype)
        assert(mod:OnPrePickupCollision(drop,hero))
        assert(hero.charge==6 and mod:GetEnergy(hero)==value-1)
        mod:OnPrePickupCollision(drop,hero)
        assert(mod:GetEnergy(hero)==value-1)
    end
    mod.energy[hero.id]=48
    local full=pickup(90,1)
    assert(mod:OnPrePickupCollision(full,hero)==false and full.EntityCollisionClass==4 and not full.playing)
    assert(mod:OnPrePickupCollision(pickup(90,1,true),hero)==true and hero.coins==9)
    assert(mod:OnPrePickupCollision(pickup(30,4),hero) and hero.keys==1 and mod:GetEnergy(hero)==48)
    mod.energy[hero.id]=0
    hero.cap,hero.charge=0,0
    assert(mod:OnPrePickupCollision(pickup(30,4),hero) and hero.keys==2 and mod:GetEnergy(hero)==6)
    local custom=pickup(90,95)
    custom.data.ChargeValue=9
    assert(mod:OnPrePickupCollision(custom,hero) and mod:GetEnergy(hero)==15)
    mod:RegisterBatteryValue(1337,12,7)
    assert(mod:OnPrePickupCollision(pickup(1337,12),hero) and mod:GetEnergy(hero)==22)
    assert(mod:OnPrePickupCollision(pickup(90,96),hero)==nil)
    hero.cap,hero.charge=6,4
    local shop=pickup(90,3,true)
    assert(mod:OnPrePickupCollision(shop,hero)==nil)
    hero.charge=6
    mod:OnChargePurchase(shop,hero)
    mod:OnChargePurchase(shop,hero)
    assert(mod:GetEnergy(hero)==44)
    print("Charge pickups OK: keys, four batteries, overflow, push, custom values and shop")
end

-- Mom's Knife + Tech X: the mod steps aside and lets the game's own knife
-- throw (with its Tech X laser ring and charge bar) run. Knife alone still
-- uses the mod's DoT claw with the knife weapon hidden.
do
    ID_SPIRIT_SWORD, ID_TRISAGION, ID_MONSTROS_LUNG = 579, 533, 229
    WeaponType = { WEAPON_TEARS=1, WEAPON_LASER=3, WEAPON_KNIFE=4,
        WEAPON_MONSTROS_LUNGS=7, WEAPON_SPIRIT_SWORD=13 }
    function mod:EndingGuardActive() return false end
    function mod:IsZekrom() return true end
    local function player(id, items)
        local p = { id = id, items = items, data = {}, charges = {},
            enabled = { [WeaponType.WEAPON_KNIFE]=true, [WeaponType.WEAPON_TEARS]=true,
                        [WeaponType.WEAPON_LASER]=true } }
        function p:GetData() return self.data end
        function p:Exists() return true end
        function p:IsDead() return false end
        function p:GetCollectibleNum(want)
            local n = 0
            for _, v in ipairs(self.items) do if v == want then n = n + 1 end end
            return n
        end
        function p:HasCollectible(want)
            for _, v in ipairs(self.items) do if v == want then return true end end
            return false
        end
        function p:EnableWeaponType(wt, on) self.enabled[wt] = on == true end
        function p:GetWeapon(slot)
            return { GetWeaponType = function() return WeaponType.WEAPON_KNIFE end,
                     GetCharge = function() return self.charges[slot] or 0 end,
                     SetCharge = function(_, v) self.charges[slot] = v end,
                     GetMainEntity = function() return nil end }
        end
        return p
    end
    assert(load(part("local overrideItems = { 678, 52, 168, 118, 329 }", "function mod:HasMilkFire")
        .. part("function mod:HideMomKnifeWeapon", "function mod:OnKnifeInitOrUpdate")))()
    mod.trisagionMode, mod.spiritSwordMode, mod.momKnifeMode = {}, {}, {}
    mod.tearsDisabled, mod.techLaserDisabled, mod.lungDisabled = {}, {}, {}
    mod.momKnifeCount = {}

    local knife = player(91, {114})
    mod:UpdateMomKnifeState(knife)
    assert(mod.momKnifeMode[91] == true and knife.enabled[WeaponType.WEAPON_KNIFE] == false
        and knife.enabled[WeaponType.WEAPON_TEARS] == false)
    assert(mod:HasClawOverride(knife) == false, "knife alone must keep the DoT claw")

    local both = player(92, {114, 395})
    mod:UpdateMomKnifeState(both)
    assert(mod.momKnifeMode[92] == nil, "knife + Tech X must leave mom-knife mode")
    assert(mod:HasClawOverride(both) == true, "knife + Tech X must yield to the native throw")
    mod.tearsDisabled[92] = true
    mod:OnPrePlayerUpdate(both)
    assert(both.enabled[WeaponType.WEAPON_KNIFE] == true, "the knife weapon must stay enabled")
    assert(both.enabled[WeaponType.WEAPON_TEARS] == true, "tears must stay enabled for the native charge")
    assert(both.charges[1] == nil, "the charge must not be zeroed with Tech X")

    -- Knife + Tech X picked up mid-run (was in mom-knife mode): state recovers.
    local gained = player(93, {114})
    mod:UpdateMomKnifeState(gained)
    assert(mod.momKnifeMode[93] == true and gained.enabled[WeaponType.WEAPON_KNIFE] == false)
    gained.items = {114, 395}
    mod:UpdateMomKnifeState(gained)
    assert(mod.momKnifeMode[93] == nil and gained.enabled[WeaponType.WEAPON_KNIFE] == true
        and gained.enabled[WeaponType.WEAPON_TEARS] == true)
    mod:OnPrePlayerUpdate(gained)
    assert(gained.enabled[WeaponType.WEAPON_KNIFE] == true)

    -- Losing Tech X returns to the mod's knife claw.
    gained.items = {114}
    mod:UpdateMomKnifeState(gained)
    assert(mod.momKnifeMode[93] == true and gained.enabled[WeaponType.WEAPON_KNIFE] == false)
    -- Picking Tech X up is also noticed by the pre-update hook directly.
    gained.items = {114, 395}
    mod:OnPrePlayerUpdate(gained)
    assert(mod.momKnifeMode[93] == nil and gained.enabled[WeaponType.WEAPON_KNIFE] == true
        and gained.enabled[WeaponType.WEAPON_TEARS] == true)

    -- Spirit Sword still wins the override: the claw stays and the knife is hidden.
    local sword = player(94, {114, 395, 579})
    mod:OnPrePlayerUpdate(sword)
    assert(mod.spiritSwordMode[94] == true and sword.enabled[WeaponType.WEAPON_KNIFE] == false)
    mod.spiritSwordMode[94] = nil
    print("Mom's Knife + Tech X mock OK: native throw yields claw, knife alone keeps DoT claw")
end

-- The nightmare portrait must stay centered after a change of resolution.
do
    local hooks = {}
    ModCallbacks.MC_POST_NIGHTMARE_SCENE_SHOW = 1103
    ModCallbacks.MC_POST_NIGHTMARE_SCENE_RENDER = 1102
    function mod:AddCallback(id, fn) hooks[id]=fn end
    local actor = {}
    function mod:IsZekrom(who) return who == actor end
    Isaac.GetPlayer = function() return actor end
    local width = 640
    Isaac.GetScreenWidth = function() return width end
    Isaac.GetScreenHeight = function() return 360 end
    local sleeper = {Offset=Vector(-33,5)}
    function sleeper:Load(path) self.path=path end
    function sleeper:IsLoaded() return true end
    function sleeper:Play(name) self.name=name end
    function sleeper:GetAnimation() return self.name end
    function sleeper:GetLayer(id) if id==0 then return self end end
    function sleeper:SetVisible(value) self.visible=value end
    function sleeper:Render(pos)
        assert(self.visible)
        self.output=pos+self.Offset
    end
    NightmareScene={GetPlayerExtraPortraitSprite=function() return sleeper end}
    assert(load(part("if ModCallbacks.MC_POST_NIGHTMARE_SCENE_SHOW then",
        "if ModCallbacks.MC_POST_GAME_END then")))()
    hooks[1103](mod,false)
    assert(sleeper.visible==false)
    for _,screenWidth in ipairs({480,640,853,960}) do
        width=screenWidth
        sleeper.Offset=Vector(screenWidth-600,5)
        hooks[1102](mod)
        assert(sleeper.output.X==width/2 and sleeper.output.Y==185)
        assert(sleeper.visible==false and sleeper.Offset.X==screenWidth-600)
    end
    hooks[1103](mod,true)
    assert(not mod.nightmareSleeper)
    print("Nightmare centering OK")
end
