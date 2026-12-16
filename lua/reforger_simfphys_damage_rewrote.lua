--[[-------------------------------------------------------------------------
    [Reforger] Damage Reworked

    Component damage for LVS, Glide and Simfphys.
    Spark() is taken from Simfphys: https://github.com/SpaxscE/simfphys_base

    Created by RareIridium77
    https://github.com/RareIridium77

-------------------------------------------------------------------------]]

if not simfphys then return end

local RDamage = Reforger.Damage

local isfiredamage = RDamage.IsFireDamageType
-- Needs fresh Reforger Base, without it bullets in a burning vehicle hit everyone like before.
local isbulletdamage = RDamage.IsBulletDamageType or function() return false end
local issmalldamage = RDamage.IsSmallDamageType

local ignitelimited = RDamage.IgniteLimited
local stopignitelimited = RDamage.StopLimitedFire

local handleRayDamage = RDamage.HandleRayDamage
local handleCollisionDamage = RDamage.HandleCollisionDamage
local applyPlayersDamage = RDamage.ApplyPlayersDamage
local fixDamageForce = RDamage.FixDamageForce

local devlog   = Reforger.DevLog
local safeint  = Reforger.SafeInt

local runhook  = hook.Run

local istable  = istable
local isnumber = isnumber
local IsValid  = IsValid

local CFG = Reforger.DamageConfig.Simfphys -- live convars, see reforger_bdamage_convars.lua

-- ConVars
local playerDamageConvar = GetConVar("sv_simfphys_playerdamage")
local damageConvar = GetConVar("sv_simfphys_enabledamage")

local function Simfphys_RewriteProjectileDamage(proj)
	if not IsValid(proj) then return end

	if proj.Damage and proj.BlastDamage then
		proj.Damage = CFG.Projectile * proj.Damage
		proj.BlastDamage = CFG.Projectile * proj.BlastDamage
	end
end

local function Simfphys_OnTakeDamage(self, dmginfo)
	if not self:IsInitialized() then return end
	if not damageConvar:GetBool() then return end
	if runhook("simfphysOnTakeDamage", self, dmginfo) then return end

	local Damage        = dmginfo:GetDamage()
	local DamagePos     = dmginfo:GetDamagePosition()
	local Type          = dmginfo:GetDamageType()
	local IsExplosion   = dmginfo:IsExplosionDamage()
	local IsFireDamage  = isfiredamage(self, Type)
	local IsBullet      = isbulletdamage(Type)
	local IsSmallDamage = issmalldamage(Type)

	local CriticalHit   = false

	local OldHP = self:GetCurHealth()
	local MaxHP = self:GetMaxHealth()

	self.LastAttacker = dmginfo:GetAttacker()
	self.LastInflictor = dmginfo:GetInflictor()

	fixDamageForce(dmginfo, self.LastAttacker, self)

	net.Start("simfphys_spritedamage")
		net.WriteEntity(self)
		net.WriteVector(self:WorldToLocal(DamagePos))
		net.WriteBool(false)
	net.Broadcast()

	if (LVS and Type == DMG_AIRBOAT) or dmginfo:IsDamageType(DMG_BLAST) then
		Type = DMG_DIRECT
		Damage = CFG.Blast * Damage
	end

	if IsSmallDamage then
		Damage = math.Rand(CFG.SmallMin, CFG.SmallMax)
	end

	if playerDamageConvar:GetBool() and IsFireDamage and not IsBullet then
		applyPlayersDamage(self, dmginfo)
	end

	if self.IsArmored then
		if not IsSmallDamage then
			handleRayDamage(self, dmginfo)
		end
	else
		handleRayDamage(self, dmginfo)
	end

	if IsSmallDamage and self.IsArmored then return end

	if IsExplosion and (OldHP / MaxHP) < CFG.InnerFireHealth and math.random() < CFG.InnerFireChance then
		if not self:IsOnFire() then
			ignitelimited(self)
			devlog("Inner Fire started on Simfphys vehicle!")
		end
	end

	if IsSmallDamage and OldHP <= CFG.SmallKeepHealth and OldHP >= 1 then return end

	self:ApplyDamage(Damage, Type)

	local NewHP = self:GetCurHealth()
	if (NewHP / MaxHP) < CFG.CriticalHealth then
		CriticalHit = true
	end

	if LVS and OldHP ~= NewHP and IsValid(self.LastAttacker) and self.LastAttacker:IsPlayer() and not IsFireDamage then
		net.Start("lvs_hitmarker")
			net.WriteBool(CriticalHit)
		net.Send(self.LastAttacker)
	end

	if (NewHP / MaxHP) < CFG.FireHealth and not self:IsOnFire() and not IsExplosion then
		ignitelimited(self)
	end
end

-- FROM ORIGINAL SIMFPHYS 
local function Spark( pos , normal , snd )
	local effectdata = EffectData()
	effectdata:SetOrigin( pos - normal )
	effectdata:SetNormal( -normal )
	util.Effect( "stunstickimpact", effectdata, true, true )
	
	if snd then
		sound.Play( Sound( snd ), pos, 75)
	end
end

-- IN MAIN CHANGES IS THAT COLLISION WILL SEND DMG_CRUSH NOT DMG_GENERIC
local function Simfphys_PhysicsCollide(self, data, physobj)
	if runhook("simfphysPhysicsCollide", self, data, physobj) then return end

	local hitEnt = data.HitEntity

	if IsValid(hitEnt) then
		if hitEnt:IsNPC() or hitEnt:IsNextBot() or hitEnt:IsPlayer() then
			Spark(data.HitPos, data.HitNormal, "MetalVehicle.ImpactSoft")
			return
		end
	end

	if data.Speed > CFG.SpeedMin and data.DeltaTime > CFG.CollisionDelay then
		local pos = data.HitPos
		local damageType = DMG_CRUSH

		if IsValid(hitEnt) and hitEnt:IsVehicle() then
			damageType = DMG_VEHICLE
		end

		local function applyCollisionDamage(damageAmount)
			local dmginfo = DamageInfo()
			dmginfo:SetDamage(damageAmount * CFG.CollisionScale)
			dmginfo:SetDamageType(damageType)
			dmginfo:SetAttacker(self)
			dmginfo:SetInflictor(self)
			dmginfo:SetDamagePosition(pos)

			handleCollisionDamage(self, dmginfo)

			self:TakeDamageInfo(dmginfo)
		end

		if data.Speed > CFG.SpeedHard then
			Spark(pos, data.HitNormal, "MetalVehicle.ImpactHard")
			self:HurtPlayers(CFG.HurtHard)
			applyCollisionDamage((data.Speed / CFG.DivHard) * simfphys.DamageMul)
		else
			Spark(pos, data.HitNormal, "MetalVehicle.ImpactSoft")

			if data.Speed > CFG.SpeedLight then
				if not (IsValid(hitEnt) and hitEnt:IsPlayer()) then
					if simfphys.DamageMul > 1 then
						applyCollisionDamage((data.Speed / CFG.DivLight) * simfphys.DamageMul)
					end
				end
			end

			if data.Speed > CFG.SpeedMedium then
				self:HurtPlayers(CFG.HurtMedium)
				applyCollisionDamage((data.Speed / CFG.DivMedium) * simfphys.DamageMul)
			end
		end
	end
end

local function Simfphys_RewriteDamageSystem(simfphys_obj)
	if not IsValid(simfphys_obj) then return end

	local class = simfphys_obj:GetClass()

	-- Rewrite projectile damage
	if class == "simfphys_tankprojectile" then
		devlog(string.gsub("Overriding damage system for: +", "+", tostring(simfphys_obj)))
		Simfphys_RewriteProjectileDamage(simfphys_obj)
		return
	end

	-- Rewriting gibs (if allowed)
	if class == "gmod_sent_vehicle_fphysics_gib" and simfphys_obj.MakeSound == true then
		local allowgb = safeint("gibs.keep") > 0

		if allowgb then
			simfphys_obj.reforgerGib = true
			simfphys_obj:SetCollisionGroup(COLLISION_GROUP_VEHICLE)
			simfphys_obj.Think = function() return false end
		end
		return
	end

	-- Main vehicle rewrite
	if simfphys_obj.IsSimfphyscar then
		devlog(string.gsub("Overriding damage system for: +", "+", tostring(simfphys_obj)))

		simfphys_obj.OnTakeDamage = Simfphys_OnTakeDamage
		simfphys_obj.PhysicsCollide = Simfphys_PhysicsCollide

		local repairfunc = simfphys_obj.OnRepaired
		simfphys_obj.OnRepaired = function(self)
			self:RemoveAllDecals()
			stopignitelimited(self)

			if repairfunc then
				repairfunc(self)
			end
		end
	end
end

return { Simfphys_RewriteDamageSystem }
