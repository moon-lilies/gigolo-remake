do
local _ENV = _ENV
package.preload[ "middleclass" ] = function( ... ) local arg = _G.arg;
local middleclass = {
  _VERSION     = 'middleclass v4.1.1',
  _DESCRIPTION = 'Object Orientation for Lua',
  _URL         = 'https://github.com/kikito/middleclass',
  _LICENSE     = [[
    MIT LICENSE

    Copyright (c) 2011 Enrique García Cota

    Permission is hereby granted, free of charge, to any person obtaining a
    copy of this software and associated documentation files (the
    "Software"), to deal in the Software without restriction, including
    without limitation the rights to use, copy, modify, merge, publish,
    distribute, sublicense, and/or sell copies of the Software, and to
    permit persons to whom the Software is furnished to do so, subject to
    the following conditions:

    The above copyright notice and this permission notice shall be included
    in all copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS
    OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
    MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
    IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
    CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
    TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
    SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
  ]]
}

local function _createIndexWrapper(aClass, f)
  if f == nil then
    return aClass.__instanceDict
  elseif type(f) == "function" then
    return function(self, name)
      local value = aClass.__instanceDict[name]

      if value ~= nil then
        return value
      else
        return (f(self, name))
      end
    end
  else -- if  type(f) == "table" then
    return function(self, name)
      local value = aClass.__instanceDict[name]

      if value ~= nil then
        return value
      else
        return f[name]
      end
    end
  end
end

local function _propagateInstanceMethod(aClass, name, f)
  f = name == "__index" and _createIndexWrapper(aClass, f) or f
  aClass.__instanceDict[name] = f

  for subclass in pairs(aClass.subclasses) do
    if rawget(subclass.__declaredMethods, name) == nil then
      _propagateInstanceMethod(subclass, name, f)
    end
  end
end

local function _declareInstanceMethod(aClass, name, f)
  aClass.__declaredMethods[name] = f

  if f == nil and aClass.super then
    f = aClass.super.__instanceDict[name]
  end

  _propagateInstanceMethod(aClass, name, f)
end

local function _tostring(self) return "class " .. self.name end
local function _call(self, ...) return self:new(...) end

local function _createClass(name, super)
  local dict = {}
  dict.__index = dict

  local aClass = { name = name, super = super, static = {},
                   __instanceDict = dict, __declaredMethods = {},
                   subclasses = setmetatable({}, {__mode='k'})  }

  if super then
    setmetatable(aClass.static, {
      __index = function(_,k)
        local result = rawget(dict,k)
        if result == nil then
          return super.static[k]
        end
        return result
      end
    })
  else
    setmetatable(aClass.static, { __index = function(_,k) return rawget(dict,k) end })
  end

  setmetatable(aClass, { __index = aClass.static, __tostring = _tostring,
                         __call = _call, __newindex = _declareInstanceMethod })

  return aClass
end

local function _includeMixin(aClass, mixin)
  assert(type(mixin) == 'table', "mixin must be a table")

  for name,method in pairs(mixin) do
    if name ~= "included" and name ~= "static" then aClass[name] = method end
  end

  for name,method in pairs(mixin.static or {}) do
    aClass.static[name] = method
  end

  if type(mixin.included)=="function" then mixin:included(aClass) end
  return aClass
end

local DefaultMixin = {
  __tostring   = function(self) return "instance of " .. tostring(self.class) end,

  initialize   = function(self, ...) end,

  isInstanceOf = function(self, aClass)
    return type(aClass) == 'table'
       and type(self) == 'table'
       and (self.class == aClass
            or type(self.class) == 'table'
            and type(self.class.isSubclassOf) == 'function'
            and self.class:isSubclassOf(aClass))
  end,

  static = {
    allocate = function(self)
      assert(type(self) == 'table', "Make sure that you are using 'Class:allocate' instead of 'Class.allocate'")
      return setmetatable({ class = self }, self.__instanceDict)
    end,

    new = function(self, ...)
      assert(type(self) == 'table', "Make sure that you are using 'Class:new' instead of 'Class.new'")
      local instance = self:allocate()
      instance:initialize(...)
      return instance
    end,

    subclass = function(self, name)
      assert(type(self) == 'table', "Make sure that you are using 'Class:subclass' instead of 'Class.subclass'")
      assert(type(name) == "string", "You must provide a name(string) for your class")

      local subclass = _createClass(name, self)

      for methodName, f in pairs(self.__instanceDict) do
        if not (methodName == "__index" and type(f) == "table") then
          _propagateInstanceMethod(subclass, methodName, f)
        end
      end
      subclass.initialize = function(instance, ...) return self.initialize(instance, ...) end

      self.subclasses[subclass] = true
      self:subclassed(subclass)

      return subclass
    end,

    subclassed = function(self, other) end,

    isSubclassOf = function(self, other)
      return type(other)      == 'table' and
             type(self.super) == 'table' and
             ( self.super == other or self.super:isSubclassOf(other) )
    end,

    include = function(self, ...)
      assert(type(self) == 'table', "Make sure you that you are using 'Class:include' instead of 'Class.include'")
      for _,mixin in ipairs({...}) do _includeMixin(self, mixin) end
      return self
    end
  }
}

function middleclass.class(name, super)
  assert(type(name) == 'string', "A name (string) is needed for the new class")
  return super and super:subclass(name) or _includeMixin(_createClass(name), DefaultMixin)
end

setmetatable(middleclass, { __call = function(_, ...) return middleclass.class(...) end })

return middleclass
end
end

do
local _ENV = _ENV
package.preload[ "std.strict" ] = function( ... ) local arg = _G.arg;
--[[
 Strict variable declarations for Lua 5.1, 5.2, 5.3, 5.4 & 5.5
 Copyright (C) 2006-2026 std.strict authors
]]
--[[--
 Diagnose uses of undeclared variables.

 All variables(including functions!) must be "declared" through a regular
 assignment(even assigning `nil` will do) in a strict scope before being
 used anywhere or assigned to inside a nested scope.

 Use the callable returned by this module to interpose a strictness check
 proxy table to the given environment.   The callable runs `setfenv`
 appropriately in Lua 5.1 interpreters to ensure the semantic equivalence.

 @module std.strict
]]


local setfenv = rawget(_G, 'setfenv') or function() end
local debug_getinfo = debug.getinfo


-- Return callable objects.
-- @function callable
-- @param x an object or primitive
-- @return *x* if *x* can be called, otherwise `nil`
-- @usage
--   (callable(functable) or function()end)(args, ...)
local function callable(x)
   -- Careful here!
   -- Most versions of Lua don't recurse functables, so make sure you
   -- always put a real function in __call metamethods.  Consequently,
   -- no reason to recurse here.
   -- func=function() print 'called' end
   -- func() --> 'called'
   -- functable=setmetatable({}, {__call=func})
   -- functable() --> 'called'
   -- nested=setmetatable({}, {__call=function(self, ...) return functable(...)end})
   -- nested() -> 'called'
   -- notnested=setmetatable({}, {__call=functable})
   -- notnested()
   -- --> stdin:1: attempt to call global 'nested' (a table value)
   -- --> stack traceback:
   -- -->	stdin:1: in main chunk
   -- -->		[C]: in ?
   if type(x) == 'function' or (getmetatable(x) or {}).__call then
      return x
   end
end


-- Return named metamethod, if callable, otherwise `nil`.
-- @param x item to act on
-- @string n name of metamethod to look up
-- @treturn function|nil metamethod function, if callable, otherwise `nil`
local function getmetamethod(x, n)
   return callable((getmetatable(x) or {})[n])
end


-- Length of a string or table object without using any metamethod.
-- @function rawlen
-- @tparam string|table x object to act on
-- @treturn int raw length of *x*
-- @usage
--    --> 0
--    rawlen(setmetatable({}, {__len=function() return 42}))
local function rawlen(x)
   -- Lua 5.1 does not implement rawlen, and while # operator ignores
   -- __len metamethod, `nil` in sequence is handled inconsistently.
   if type(x) ~= 'table' then
      return #x
   end

   local n = #x
   for i = 1, n do
      if x[i] == nil then
         return i -1
      end
   end
   return n
end


-- Deterministic, functional version of core Lua `#` operator.
--
-- Respects `__len` metamethod (like Lua 5.2+).   Otherwise, always return
-- one less than the lowest integer index with a `nil` value in *x*, where
-- the `#` operator implementation might return the size of the array part
-- of a table.
-- @function len
-- @param x item to act on
-- @treturn int the length of *x*
-- @usage
--    x = {1, 2, 3, nil, 5}
--    --> 5 3
--    print(#x, len(x))
local function len(x)
   return (getmetamethod(x, '__len') or rawlen)(x)
end


-- Like Lua `pairs` iterator, but respect `__pairs` even in Lua 5.1.
-- @function pairs
-- @tparam table t table to act on
-- @treturn function iterator function
-- @treturn table *t*, the table being iterated over
-- @return the previous iteration key
-- @usage
--    for k, v in pairs {'a', b='c', foo=42} do process(k, v) end
local pairs = (function(f)
   if not f(setmetatable({},{__pairs=function() return false end})) then
      return f
   end

   return function(t)
      return(getmetamethod(t, '__pairs') or f)(t)
   end
end)(pairs)


-- What kind of variable declaration is this?
-- @treturn string 'C', 'Lua' or 'main'
local function what()
   local d = debug_getinfo(3, 'S')
   return d and d.what or 'C'
end


return setmetatable({
   --- Module table.
   -- @table strict
   -- @string version release version identifier


   --- Require variable declarations before use in scope *env*.
   --
   -- Normally the module @{strict:__call} metamethod is all you need,
   -- but you can use this method for more complex situations.
   -- @function strict
   -- @tparam table env lexical environment table
   -- @treturn table *env* proxy table with metamethods to enforce strict
   --    declarations
   -- @usage
   --   local _ENV = setmetatable({}, {__index = _G})
   --   if require 'std._debug'.strict then
   --      _ENV = require 'std.strict'.strict(_ENV)
   --   end
   --   -- ...and for Lua 5.1 compatibility, without triggering undeclared
   --   -- variable error:
   --   if rawget(_G, 'setfenv') ~= nil then
   --      setfenv(1, _ENV)
   --   end
   strict = function(env)
      -- The set of declared variables in this scope.
      local declared = {}

      --- Environment Metamethods
      -- @section environmentmetamethods

      return setmetatable({}, {
         --- Detect dereference of undeclared variable.
         -- @function env:__index
         -- @string n name of the variable being dereferenced
         __index = function(_, n)
            local v = env[n]
            if v ~= nil then
               declared[n] = true
            elseif not declared[n] and what() ~= 'C' then
               error("variable '" .. n .. "' is not declared", 2)
            end
            return v
         end,

         --- Proxy `len` calls.
         -- @function env:__len
         -- @tparam table t strict table
         __len = function() return len(env) end,

         --- Detect assignment to undeclared variable.
         -- @function env:__newindex
         -- @string n name of the variable being declared
         -- @param v initial value of the variable
         __newindex = function(_, n, v)
            local x = env[n]
            if x == nil and not declared[n] then
               local w = what()
               if w ~= 'main' and w ~= 'C' then
                  error("assignment to undeclared variable '" .. n .. "'", 2)
               end
            end
            declared[n] = true
            env[n] = v
         end,

         --- Proxy `pairs` calls.
         -- @function env:__pairs
         -- @tparam table t strict table
         __pairs = function()
            return pairs(env)
         end,
      })
   end,
}, {
   --- Module Metamethods
   -- @section modulemetamethods

   --- Enforce strict variable declarations in *env*.
   -- @function strict:__call
   -- @tparam table env lexical environment table
   -- @tparam[opt=1] int level stack level for `setfenv`, 1 means
   --    set caller's environment
   -- @treturn table *env* which must be assigned to `_ENV`
   -- @usage
   --   local _ENV = require 'std.strict'(_G)
   __call = function(self, env, level)
      env = self.strict(env)
      setfenv(1 + (level or 1), env)
      return env
   end,

   --- Lazy loading of strict submodules.
   -- Don't load everything on initial startup, wait until first attempt
   -- to access a submodule, and then load it on demand.
   -- @function __index
   -- @string name submodule name
   -- @treturn table|nil the submodule that was loaded to satisfy the missing
   --    `name`, otherwise `nil` if nothing was found
   -- @usage
   --   local strict = require 'std.strict'
   --   local version = strict.version
   __index = function(self, name)
      local ok, t = pcall(require, 'std.strict.' .. name)
      if ok then
         rawset(self, name, t)
         return t
      end
   end,
})
end
end

-- title:   game title
-- author:  game developer, email, etc.
-- desc:    short description
-- site:    website link
-- license: MIT License (change this to your license of choice)
-- version: 0.1
-- script:  lua

local _ENV = require 'std.strict' (_G)

local class = require 'middleclass'
local Vector2 = class('Vector2')

-- ===== RULES (from the original) =====
local MEN          = 7      -- gigolos per round
local TURNS        = 3      -- lives
local VISIT_COST   = 20     -- price of a visit
local ATM_STEP     = 55     -- cash per ATM use
local ATM_MAX      = 220    -- most cash you can carry from the ATM
local MUGGER_LIMIT = 100    -- mugger comes out when money > this

-- ===== TUNING (all speeds are pixels per frame) =====
local SPEED_WALK   = 1.0
local SPEED_RUN    = 1.35   -- hold A or B (Z or X on a keyboard)
local SPEED_POLICE = SPEED_RUN -- chasing police match the player's run speed;
                               -- the stun is what lets them catch up
local SPEED_PATROL = 0.8    -- police strolling the streets
local SPEED_MUGGER = 1.1    -- catches a walker, loses to a runner
local SPEED_MAN    = 1.4    -- gigolo walking to his house (faster now that
                            -- they go one at a time)
local CHASE_TIME   = 420    -- police give up after this many frames
local STUN_TIME    = 90     -- frames the lady sits on the ground
local PATROL_PAUSE = 30     -- frames police idle after reaching a patrol goal
local SCENE_TIME   = 300    -- bedroom scene length (5 seconds)
local JAIL_TIME    = 150    -- length of the BUSTED screen
local SCORE_VISIT  = 100    -- points for a visit
local SCORE_STROKE = 10     -- bonus per up/down alternation
local MUGGER_FINE  = 100    -- points lost when mugged (score never below 0)
local VICTORY_BASE = 3969   -- bonus for visiting all seven gigolos
local LIFE_BONUS   = 1000   -- extra victory bonus per life remaining
local VICTORY_STEP = 45     -- frames between victory screen lines appearing
local FLASH_HALF   = 8      -- frames of one "on" or "off" phase of a flash
local FLASH_LEN    = FLASH_HALF*4 -- two flashes = on,off,on,off
local DOOR_X,DOOR_W = 12,11 -- door position inside a house sprite

-- ===== LAYOUT =====
local W,H,TOP = 240,136,9           -- screen size, top of the playfield
local HW,HH,SC = 35,20,5            -- house hitbox size, sprite scale
local COLS = {13,74,134,195}        -- house x positions
local ROWS = {18,49,80}             -- house y positions
local ATM  = {x=25, y=112,w=35,h=20,id=262}
local JAIL = {x=148,y=112,w=35,h=20,id=263}
local JD   = {x=182,y=110}  -- jail door (where gigolos/mugger appear)

-- Sprite ids. Each actor has 3 frames: standing, walk 1, walk 2.
local FRAMES = {
   lady   = {264,265,266},
   police = {267,268,269},
   man    = {270,271,286},   -- gigolo (his 2nd walk frame lives at 286)
   mugger = {283,284,285},
}
local SIT   = 280  -- lady sitting on the ground (stunned)
local WHITE = 16   -- add to a house sprite id to get its white flash version

local CS,GW,GH = 4,60,34    -- pathfinding grid: cell size, width, height
local DX,DY = {1,-1,0,0},{0,0,1,-1}  -- right, left, down, up
local MOSAIC = {2,3,4,1,12,14,15}    -- colors for the censor mosaic
local flr = math.floor

-- ===== STATE =====
local houses,solids,men = {},{},{}   -- houses, collision rects, gigolos
local free,jfield,pfield             -- walkable cells, BFS fields (see below)
local player,police,mugger,scene
local state,t,turns,round,left = "menu",0,TURNS,1,0
local msg,msgT,jailT,introEnd = "",0,0,0
local sent,introWait = 0,0   -- gigolos released so far / pause before the first
local bedroomTotal,vBonus,vTimer = 0,0,0  -- bedroom points this run / victory
                                          -- bonus / victory screen timer

-- ===== COLLISION =====

-- Do entity e and rectangle r overlap?
-- The hitbox is 4x7 inside the 8x8 sprite.
function hit(e,r)
   local bx,by=e.x+2,e.y+1
   return bx<r.x+r.w and bx+4>r.x and by<r.y+r.h and by+7>r.y
end

-- Would an entity standing at (x,y) be off-screen or inside something solid?
function blocked(x,y)
   if x+2<0 or y+1<TOP or x+6>W or y+8>H then return true end
   local e={x=x,y=y}
   for i=1,#solids do
      if hit(e,solids[i]) then return true end
   end
   return false
end

-- Which solid (house, ATM, jail) would an entity at (x,y) bump into?
function bumped(x,y)
   local e={x=x,y=y}
   for i=1,#solids do
      if hit(e,solids[i]) then return solids[i] end
   end
end

-- Move e by (dx,dy), one axis at a time so it slides along walls.
-- Returns true if it moved at all.
function step(e,dx,dy)
   local moved=false
   if dx~=0 and not blocked(e.x+dx,e.y) then e.x=e.x+dx moved=true end
   if dy~=0 and not blocked(e.x,e.y+dy) then e.y=e.y+dy moved=true end
   return moved
end

-- Are two entities close enough to count as touching?
function touch(a,b)
   return math.abs(a.x-b.x)<5 and math.abs(a.y-b.y)<6
end

-- Move e straight toward (tx,ty) by at most sp pixels, facing the way it goes.
function moveToward(e,tx,ty,sp)
   local dx,dy=tx-e.x,ty-e.y
   local d=math.sqrt(dx*dx+dy*dy)
   if d<0.01 then return end
   if math.abs(dx)>0.2 then e.dir=dx>0 and 1 or -1 end
   if d>sp then dx,dy=dx/d*sp,dy/d*sp end
   step(e,dx,dy)
end

-- ===== PATHFINDING (grid BFS so chasers follow the streets) =====
-- The screen is cut into CS x CS cells. `free` says which cells an entity
-- can stand in. A BFS "field" maps each cell to its distance from a goal
-- cell, so any entity can walk downhill through the field to reach it.

-- Mark every grid cell as walkable or not.
function buildGrid()
   free={}
   for cy=0,GH-1 do
      for cx=0,GW-1 do
         free[cx+cy*GW]=not blocked(cx*CS+2-4, cy*CS+2-4.5)
      end
   end
end

-- Breadth-first search outward from cell (tx,ty).
-- Returns a table: cell index -> steps to the goal.
function bfs(tx,ty)
   local d,q={},{tx+ty*GW}
   d[q[1]]=0
   local head=1
   while head<=#q do
      local k=q[head]
      head=head+1
      local cx,cy=k%GW,k//GW
      for i=1,4 do
         local nx,ny=cx+DX[i],cy+DY[i]
         if nx>=0 and nx<GW and ny>=0 and ny<GH then
            local nk=nx+ny*GW
            if free[nk] and d[nk]==nil then
               d[nk]=d[k]+1
               q[#q+1]=nk
            end
         end
      end
   end
   return d
end

-- Closest walkable cell to (cx,cy), searching outward in square rings.
function nearestFree(cx,cy)
   cx=math.max(0,math.min(GW-1,cx))
   cy=math.max(0,math.min(GH-1,cy))
   for r=0,4 do
      for dy=-r,r do
         for dx=-r,r do
            if math.max(math.abs(dx),math.abs(dy))==r then
               local x,y=cx+dx,cy+dy
               if x>=0 and x<GW and y>=0 and y<GH and free[x+y*GW] then
                  return x,y
               end
            end
         end
      end
   end
end

-- Take one step for entity e downhill through `field`.
-- Once it reaches the goal cell it heads straight for tgt (if given).
-- Returns e's distance from the goal, or false if it can't path.
function navMove(e,field,sp,tgt)
   if not field then return false end
   local cx,cy=nearestFree(flr((e.x+4)/CS),flr((e.y+4.5)/CS))
   if not cx then return false end
   local dcur=field[cx+cy*GW]
   if not dcur then return false end
   if dcur==0 and tgt then
      moveToward(e,tgt.x,tgt.y,sp)
      return 0
   end
   -- find the neighboring cell closest to the goal
   local best,bx,by=dcur
   for i=1,4 do
      local nx,ny=cx+DX[i],cy+DY[i]
      if nx>=0 and nx<GW and ny>=0 and ny<GH then
         local nd=field[nx+ny*GW]
         if nd and nd<best then best,bx,by=nd,nx,ny end
      end
   end
   if bx then
      moveToward(e,bx*CS+2-4,by*CS+2-4.5,sp)
   else
      moveToward(e,cx*CS+2-4,cy*CS+2-4.5,sp)
   end
   return dcur
end

-- Rebuild the field that leads to the player (used by police and mugger).
function refreshField()
   local cx,cy=nearestFree(flr((player.x+4)/CS),flr((player.y+4.5)/CS))
   if cx then pfield=bfs(cx,cy) end
end

-- ===== WORLD SETUP =====

-- Build the houses, collision rects and BFS fields. Runs once at boot.
function buildWorld()
   houses,solids={},{}
   for r=1,3 do
      for c=1,4 do
         -- id: 6 house sprites (256-261), repeating by row and column
         local h={x=COLS[c],y=ROWS[r],
                  id=256+(r-1)*2+(c-1)%2,
                  man=false,used=false,flash=0}
         houses[#houses+1]=h
         solids[#solids+1]={x=h.x,y=h.y,w=HW,h=HH,kind="house",ref=h}
      end
   end
   solids[#solids+1]={x=ATM.x,y=ATM.y,w=ATM.w,h=ATM.h,kind="atm"}
   solids[#solids+1]={x=JAIL.x,y=JAIL.y,w=JAIL.w,h=JAIL.h,kind="jail"}
   buildGrid()
   for _,h in ipairs(houses) do
      -- each house gets its own field leading to the street below its door
      local cx=(h.x+DOOR_X+DOOR_W//2)//CS
      local cy=(h.y+HH+CS)//CS
      cx,cy=nearestFree(cx,cy)
      h.field=bfs(cx,cy)
   end
   -- field leading back to the jail door (the mugger uses it to leave)
   local jx,jy=nearestFree(flr((JD.x+4)/CS),flr((JD.y+4.5)/CS))
   jfield=bfs(jx,jy)
end

-- Show a message banner for 100 frames.
function say(s) msg=s msgT=100 end

-- Put the lady back at her starting spot.
function resetPlayerPos()
   player.x,player.y=100,117
   player.cool=0
   player.stun=0
end

-- Start a new round: choose which houses hold gigolos and line them up
-- in the jail. They are released one at a time by updateIntro().
function newRound()
   for _,h in ipairs(houses) do h.man=false h.used=false h.flash=0 end
   local pool={}
   for i=1,#houses do pool[i]=i end
   men={}
   for i=1,MEN do
      local j=math.random(#pool)
      local h=houses[pool[j]]
      table.remove(pool,j)
      h.man=true
      men[i]={x=JD.x,y=JD.y,h=h,mode="wait",dir=1,timer=0}
   end
   left=MEN
   sent=0
   introWait=40     -- short pause before the first gigolo leaves
   introEnd=0
   police.mode="off"
   mugger.mode="off"
   resetPlayerPos()
   state="intro"
end

-- Reset everything for a brand new game and begin round 1.
function startGame()
   math.randomseed(time())
   player={x=100,y=117,money=0,score=0,dir=1,mv=false,cool=0,stun=0}
   police={x=JD.x,y=JD.y,mode="off",dir=1,timer=0,pause=0}
   mugger={x=JD.x,y=JD.y,mode="off",dir=1,cool=0}
   turns=TURNS
   round=1
   pfield=nil
   bedroomTotal=0
   newRound()
end

-- ===== GAME LOGIC =====

-- Police modes: "off" (not in play), "patrol" (wandering), "chase".

-- Pick a random reachable street spot and build a field leading to it.
function pickPatrolGoal()
   for _=1,30 do
      local cx,cy=math.random(0,GW-1),math.random(0,GH-1)
      if free[cx+cy*GW] then
         police.field=bfs(cx,cy)
         return
      end
   end
end

-- Drop the police on a random street spot away from the player and
-- start them patrolling.
function spawnPolice()
   local p=police
   for _=1,50 do
      local cx,cy=math.random(0,GW-1),math.random(0,GH-1)
      if free[cx+cy*GW] then
         p.x,p.y=cx*CS+2-4,cy*CS+2-4.5
         if math.abs(p.x-player.x)+math.abs(p.y-player.y)>80 then break end
      end
   end
   p.mode="patrol"
   p.field=nil
   p.pause=0
end

-- Send the police after the player. Calling it again while they are
-- already chasing just restarts the give-up timer.
function callPolice()
   police.mode="chase"
   police.timer=CHASE_TIME
end

-- The player messed up: she falls down, stunned, and the police come.
function stunPlayer()
   player.stun=STUN_TIME
   callPolice()
end

-- Police caught the player: lose a turn and all cash, go to the BUSTED screen.
function arrest()
   turns=turns-1
   player.money=0
   player.stun=0
   police.mode="off"
   mugger.mode="off"
   mugger.cool=120
   jailT=JAIL_TIME
   state="jail"
end

-- Walked into the ATM.
function useATM()
   player.cool=30
   if player.money>=ATM_MAX then
      say("ATM LIMIT $"..ATM_MAX)
   else
      player.money=math.min(ATM_MAX,player.money+ATM_STEP)
      say("ATM +$"..ATM_STEP)
   end
end

-- Walked into a house door. Either start the bedroom scene or get in trouble.
function enterHouse(h)
   player.cool=45
   if player.money<VISIT_COST then
      say("NOT ENOUGH MONEY!")
      stunPlayer()
   elseif h.man and not h.used then
      player.money=player.money-VISIT_COST
      h.used=true
      left=left-1
      scene={t=SCENE_TIME,count=0,pulse=0,last=nil}
      state="scene"
   else
      say(h.used and "ALREADY VISITED!" or "EMPTY HOUSE!")
      stunPlayer()
   end
end

-- Doors and the ATM trigger when you walk into them.
-- (mx,my) is the movement the player is attempting this frame.
function checkBumps(mx,my)
   local p=player
   if my<0 then   -- walking up into a house: did we hit the door part?
      local s=bumped(p.x,p.y+my)
      if s and s.kind=="house" then
         local h=s.ref
         local bx=p.x+2
         if bx+4>h.x+DOOR_X and bx<h.x+DOOR_X+DOOR_W then
            enterHouse(h)
            return
         end
      end
   end
   local a
   if mx~=0 then a=bumped(p.x+mx,p.y) end
   if not (a and a.kind=="atm") and my~=0 then a=bumped(p.x,p.y+my) end
   if a and a.kind=="atm" then useATM() end
end

-- Police AI: wander the streets until called, then chase the player.
function updatePolice()
   local p=police
   if p.mode=="patrol" then
      if p.pause>0 then
         p.pause=p.pause-1
      else
         local d=p.field and navMove(p,p.field,SPEED_PATROL)
         if not d or d==0 then
            -- no goal yet, goal unreachable, or arrived: pick a new one
            if d==0 then p.pause=PATROL_PAUSE end
            pickPatrolGoal()
         end
      end
   elseif p.mode=="chase" then
      if not navMove(p,pfield,SPEED_POLICE,player) then
         moveToward(p,player.x,player.y,SPEED_POLICE)
      end
      p.timer=p.timer-1
      if touch(p,player) then arrest() return end
      if p.timer<=0 then   -- gave up: go back to patrolling
         p.mode="patrol"
         p.field=nil
         p.pause=0
      end
   end
end

-- Mugger AI: appears when you carry too much money, takes your cash and
-- some points, then leaves.
function updateMugger()
   local m=mugger
   if m.mode=="off" then
      if m.cool>0 then m.cool=m.cool-1 end
      if player.money>MUGGER_LIMIT and m.cool==0 then
         m.mode="chase"
         m.x,m.y=JD.x,JD.y
         say("MUGGER!")
      end
   elseif m.mode=="chase" then
      if not navMove(m,pfield,SPEED_MUGGER,player) then
         moveToward(m,player.x,player.y,SPEED_MUGGER)
      end
      if touch(m,player) then
         player.money=0
         -- lose up to MUGGER_FINE points, but never go below zero
         local lost=math.min(player.score,MUGGER_FINE)
         player.score=player.score-lost
         m.mode="leave"
         m.cool=600
         say(lost>0 and "MUGGED! -"..lost.." PTS" or "MUGGED!")
      elseif player.money<=MUGGER_LIMIT then
         m.mode="leave"   -- player spent down; mugger loses interest
      end
   elseif m.mode=="leave" then
      local d=navMove(m,jfield,SPEED_MUGGER)
      if not d or d==0 then m.mode="off" end
   end
end

-- Release gigolo number n from the jail.
function sendMan(n)
   men[n].mode="walk"
   sent=n
end

-- A gigolo reached his door: he goes inside, his house flashes, and the
-- next gigolo is released right away (even while the flash is playing).
function manEnters(m)
   m.mode="in"
   m.h.flash=FLASH_LEN
   if sent<MEN then sendMan(sent+1) end
end

-- Intro: gigolos walk to their houses one by one while the player watches.
function updateIntro()
   -- count down any house flashes
   for _,h in ipairs(houses) do
      if h.flash>0 then h.flash=h.flash-1 end
   end
   -- brief pause, then send the first gigolo
   if sent==0 then
      introWait=introWait-1
      if introWait<=0 then sendMan(1) end
   end
   local done = sent>=MEN   -- not done until everyone has been released
   for _,m in ipairs(men) do
      if m.mode=="walk" then
         done=false
         m.timer=m.timer+1
         local d=navMove(m,m.h.field,SPEED_MAN)
         if d==0 then m.mode="approach" end        -- reached the street below the door
         if m.timer>900 then manEnters(m) end      -- safety net if he gets stuck
      elseif m.mode=="approach" then
         done=false
         -- walk up until the house blocks him, then he is inside
         if not step(m,0,-SPEED_MAN) then manEnters(m) end
      elseif m.mode=="wait" then
         done=false
      end
   end
   if done then   -- everyone is inside: short beat, then play begins
      introEnd=introEnd+1
      if introEnd>=45 then
         spawnPolice()
         state="play"
      end
   end
end

-- One frame of normal play: player input, then police and mugger.
function updatePlay()
   local p=player
   if p.cool>0 then p.cool=p.cool-1 end
   if p.stun>0 then
      -- sitting on the ground: can't move, but everyone else keeps going
      p.stun=p.stun-1
      p.mv=false
   else
      local dx,dy=0,0
      if btn(0) then dy=-1 end   -- D-pad up
      if btn(1) then dy=1 end    -- D-pad down
      if btn(2) then dx=-1 end   -- D-pad left
      if btn(3) then dx=1 end    -- D-pad right
      -- hold A (btn 4) or B (btn 5) to run
      local sp=(btn(4) or btn(5)) and SPEED_RUN or SPEED_WALK
      p.mv = dx~=0 or dy~=0
      if p.mv then
         if p.cool==0 then checkBumps(dx*sp,dy*sp) end
         if state~="play" then return end   -- a scene may have started
         if p.stun==0 then                  -- ...or we may have just fallen
            step(p,dx*sp,dy*sp)
            if dx~=0 then p.dir=dx end
         end
      end
   end
   -- keep the chasers' map of the player fresh (every 6 frames)
   if (police.mode=="chase" or mugger.mode=="chase")
      and (not pfield or t%6==0) then
      refreshField()
   end
   updatePolice()
   if state~="play" then return end   -- we may have been arrested
   updateMugger()
end

-- All seven gigolos visited: award the bonus and show the victory screen.
-- Lives are only reset when the player chooses to continue, so the screen
-- can still show how many were left.
function winRound()
   vBonus=VICTORY_BASE+turns*LIFE_BONUS
   player.score=player.score+vBonus
   vTimer=0
   state="victory"
end

-- Bedroom scene: alternate UP and DOWN as fast as you can.
function updateScene()
   local s=scene
   local d
   if btnp(0) then d="up" elseif btnp(1) then d="down" end
   if d and d~=s.last then   -- only alternating presses count
      s.last=d
      s.count=s.count+1
      s.pulse=6              -- screen shake
   end
   if s.pulse>0 then s.pulse=s.pulse-1 end
   s.t=s.t-1
   if s.t<=0 then
      local pts=SCORE_VISIT+s.count*SCORE_STROKE
      player.score=player.score+pts
      bedroomTotal=bedroomTotal+pts
      player.cool=45
      if left<=0 then      -- every gigolo visited: victory screen
         winRound()
      else
         state="play"
      end
      say("+"..pts.." POINTS")
   end
end

-- BUSTED screen: wait, then resume (or end the game if out of turns).
function updateJail()
   jailT=jailT-1
   if jailT<=0 then
      if turns<=0 then
         state="over"
      else
         resetPlayerPos()
         spawnPolice()
         state="play"
      end
   end
end

-- Victory screen input: once every line has appeared, A continues, B quits.
function updateVictory()
   vTimer=vTimer+1
   if vTimer<VICTORY_STEP*4 then return end
   if btnp(4) then        -- A: fresh lives, new round, score carries over
      turns=TURNS
      round=round+1
      newRound()
   elseif btnp(5) then    -- B: back to the title screen
      state="menu"
   end
end

-- True on the frame A or B is pressed (menus, rules, game over).
function anyButton()
   return btnp(4) or btnp(5)
end

-- ===== DRAWING =====

-- Draw text centered horizontally. sc = scale, small = use the small font.
function ctext(s,y,c,sc,small)
   sc=sc or 1
   local w=print(s,0,-20,c,false,sc,small)   -- measure off-screen
   print(s,(W-w)//2,y,c,false,sc,small)
end

-- Draw an actor from its 3 frames {stand, walk1, walk2}, flipped to face dir.
function drawActor(e,frames,moving)
   local f = moving and 2+(t//6)%2 or 1
   spr(frames[f],flr(e.x),flr(e.y),0,1,(e.dir or 1)<0 and 1 or 0)
end

-- Draw the lady: normal, or sitting and flickering while stunned.
function drawPlayer()
   if player.stun>0 then
      if (t//4)%2==0 then   -- visible every other 4 frames = flicker
         spr(SIT,flr(player.x),flr(player.y),0,1,player.dir<0 and 1 or 0)
      end
   else
      drawActor(player,FRAMES.lady,player.mv)
   end
end

-- Top bar: remaining turns (left), cash (middle), score (right).
function drawHUD()
   for i=1,turns do spr(FRAMES.lady[1],2+(i-1)*9,0,0,1) end
   print("$"..player.money,90,1,12,false,1,true)
   local s="SC "..player.score
   local w=print(s,0,-20,12,false,1,true)
   print(s,W-w-3,1,12,false,1,true)
end

-- The streets, houses, ATM, jail and everyone walking around.
function drawWorld()
   cls(0)
   rect(0,0,W,8,9)
   for _,h in ipairs(houses) do
      local id=h.id
      -- while flashing, swap in the white sprite during the "on" phases
      if h.flash>0 and (h.flash-1)%(FLASH_HALF*2)>=FLASH_HALF then
         id=h.id+WHITE
      end
      spr(id,h.x,h.y,0,SC,0,0,1,1)
   end
   spr(ATM.id,ATM.x,ATM.y,0,SC,0,0,1,1)
   spr(JAIL.id,JAIL.x,JAIL.y,0,SC,0,0,1,1)
   for _,m in ipairs(men) do
      if m.mode=="walk" or m.mode=="approach" then
         drawActor(m,FRAMES.man,true)
      end
   end
   if police.mode=="patrol" or police.mode=="chase" then
      drawActor(police,FRAMES.police,true)
   end
   if mugger.mode=="chase" or mugger.mode=="leave" then
      drawActor(mugger,FRAMES.mugger,true)
   end
   drawPlayer()
   drawHUD()
end

-- Small black message box near the top of the playfield.
function banner(s)
   local w=print(s,0,-20,12,false,1,true)
   local x=(W-w)//2
   rect(x-3,40,w+6,9,0)
   print(s,x,42,12,false,1,true)
end

function drawMsg()
   if msgT>0 then banner(msg) end
end

-- Title screen.
function drawMenu()
   cls(0)
   ctext("GIGOLO",52,2,4)
   if (t//30)%2==0 then ctext("PRESS A OR B TO START",90,12,1,true) end
end

-- Rules page. One string per line, kept short enough for the small font.
local RULES = {
   "1. MEMORIZE  Seven gigolos leave the jail one at",
   "   a time and walk into seven of the 12 houses.",
   "2. GET CASH  Walk into the ATM for $55 at a time",
   "   (max $220). Every visit costs $20.",
   "3. VISIT  Walk into the door of a house with a",
   "   gigolo inside, then alternate UP and DOWN.",
   "4. SCORE  +100 per visit, +10 per stroke.",
   "5. DANGER  An empty house, a repeat visit, or too",
   "   little cash makes you fall down. The police on",
   "   patrol will chase you, take your cash and",
   "   cost you a turn if they catch you.",
   "6. MUGGER  Carry over $100 and a mugger chases",
   "   you. He takes your cash and up to 100 points!",
   "7. Lose all your turns and the game is over.",
}

function drawRules()
   cls(0)
   ctext("HOW TO PLAY",2,4,1)
   for i,s in ipairs(RULES) do
      print(s,8,8+i*7,12,false,1,true)
   end
   ctext("D-PAD: MOVE     HOLD A / B (Z / X): RUN",112,13,1,true)
   if (t//30)%2==0 then ctext("PRESS A OR B TO CONTINUE",124,6,1,true) end
end

-- Censored bedroom scene: shifting mosaic, stroke counter, next-press arrow.
function drawScene()
   local s=scene
   local sh = s.pulse>0 and math.random(-2,2) or 0   -- shake on each stroke
   for by=0,16 do
      for bx=0,29 do
         local v=(bx*37+by*91+(s.t//6)*53+bx*by)%#MOSAIC+1
         rect(bx*8+sh,by*8,8,8,MOSAIC[v])
      end
   end
   rect(60,52,120,30,0)
   rectb(60,52,120,30,12)
   ctext("CENSORED",58,2,2)
   ctext("ALTERNATE UP / DOWN!",72,12,1,true)
   rect(0,0,W,9,0)
   ctext("STROKES: "..s.count.."   BONUS +"..(s.count*SCORE_STROKE),2,12,1,true)
   circ(120,108,13,0)
   if s.last=="up" then
      tri(120,118,111,100,129,100,12)   -- press down next
   else
      tri(120,98,111,116,129,116,12)    -- press up next
   end
   rect(0,H-4,W*s.t/SCENE_TIME,4,6)     -- time remaining bar
end

function drawJail()
   cls(0)
   for i=8,W,24 do rect(i,0,5,H,13) end   -- cell bars
   rect(50,40,140,56,0)
   rectb(50,40,140,56,12)
   ctext("BUSTED!",48,2,3)
   ctext("CASH SEIZED   TURNS LEFT: "..turns,76,12,1,true)
end

-- Victory screen: lines appear one after another, stacking up.
function drawVictory()
   cls(0)
   ctext("VICTORY!",8,4,3)
   local n=vTimer//VICTORY_STEP   -- how many lines are showing
   if n>=1 then
      ctext("VICTORY BONUS: "..vBonus,44,12,1,true)
      ctext("("..VICTORY_BASE.." + "..turns.." x "..LIFE_BONUS..")",54,13,1,true)
   end
   if n>=2 then ctext("BEDROOM POINTS: "..bedroomTotal,70,12,1,true) end
   if n>=3 then ctext("TOTAL SCORE: "..player.score,88,4,1) end
   if n>=4 and (t//30)%2==0 then
      ctext("CONTINUE?  A = YES    B = NO",112,6,1,true)
   end
end

function drawOver()
   cls(0)
   ctext("GAME OVER",40,2,3)
   ctext("SCORE: "..player.score,74,12,1,true)
   if (t//30)%2==0 then ctext("PRESS A OR B TO CONTINUE",100,6,1,true) end
end

-- ===== MAIN LOOP =====
-- Build the static world once. The game itself starts from the menu.
buildWorld()

function TIC()
   t=t+1
   if msgT>0 then msgT=msgT-1 end

   if state=="menu" then
      drawMenu()
      if anyButton() then state="rules" end
   elseif state=="rules" then
      drawRules()
      if anyButton() then startGame() end   -- startGame() sets state to "intro"
   elseif state=="intro" then
      updateIntro()
      drawWorld()
      banner("MEMORIZE THE HOUSES!")
   elseif state=="play" then
      updatePlay()
      if state=="play" then   -- skip drawing if play just ended this frame
         drawWorld()
         drawMsg()
      end
   elseif state=="scene" then
      updateScene()
      if state=="scene" then drawScene() end
   elseif state=="jail" then
      drawJail()
      updateJail()
   elseif state=="victory" then
      drawVictory()
      updateVictory()
   elseif state=="over" then
      drawOver()
      if anyButton() then state="menu" end
   end
end

-- <TILES>
-- 000:0000000000000000000000000000000044444440044444000404040004044400
-- 001:0000000000000000000000000000000044444440444444404404004044044440
-- 002:0000000000000000000000000000000004444000444444404040404044444040
-- 003:0000000000000000000000000000000000004440444444404040004040444440
-- 004:0000000000000000000000000000000044400000444444404040004040400040
-- 005:0000000000000000000000000000000000444000444444404040404044404440
-- 006:00000000000000000000000000000000eeeeeee0eeee00e0ee0e00eeee0eeee0
-- 007:000000000000000000000000eeeeeeeee0e00e0eeeeeeeeee0e00e0eeeeeeeee
-- 008:0001100000111000000100000001100000110000001100000001000000011000
-- 009:0001100000111000000100000011100000110000000100000010100000101100
-- 010:0009900000099000000900000009999000099000000990000009090000090990
-- 011:0009900000099000000900000009999000099000000990000090900000909900
-- 012:0001100000011000000100000011111001011000010111000001001000100000
-- 013:0001100000011000000100000001100000011000000110000000100000001100
-- 014:0001100000011000000100000011100001011110010110000001010000100010
-- 025:0001100000111000000100000011100000110000000100000110100001001100
-- 029:0009900000099000000090000009900000099000000990000009000000990000
-- </TILES>

-- <SPRITES>
-- 000:4444444004444400040404000404440000000000000000000000000000000000
-- 001:4444444044444440440400404404444000000000000000000000000000000000
-- 002:0444400044444440404040404444404000000000000000000000000000000000
-- 003:0000444044444440404000404044444000000000000000000000000000000000
-- 004:4440000044444440404000404040004000000000000000000000000000000000
-- 005:0044400044444440404040404440444000000000000000000000000000000000
-- 006:ddddddd0dd0d00d0dd0d00dddd0dddd000000000000000000000000000000000
-- 007:ddddddd0d0d0d0d0d0d0d0d0d0d0d0d0ddddddd0000000000000000000000000
-- 008:0001100000111000000100000001100000110000001100000001000000011000
-- 009:0001100000111000000100000011100000110000000100000010100000101100
-- 010:0001100000111000000100000011100000110000000100000110100001001100
-- 011:0009900000099000000900000009900000099000000990000000900000009900
-- 012:0009900000099000000900000009999000099000000990000009090000090990
-- 013:0009900000099000000900000009999000099000000990000090900000909900
-- 014:0001100000011000000100000001100000011000000110000000100000001100
-- 015:0001100000011000000100000011100001011110010110000001010000100010
-- 016:ccccccc00ccccc000c0c0c000c0ccc0000000000000000000000000000000000
-- 017:ccccccc0ccccccc0cc0c00c0cc0cccc000000000000000000000000000000000
-- 018:0cccc000ccccccc0c0c0c0c0ccccc0c000000000000000000000000000000000
-- 019:0000ccc0ccccccc0c0c000c0c0ccccc000000000000000000000000000000000
-- 020:ccc00000ccccccc0c0c000c0c0c000c000000000000000000000000000000000
-- 021:00ccc000ccccccc0c0c0c0c0ccc0ccc000000000000000000000000000000000
-- 024:0001100000111000000100000001001000011110000000000000000000000000
-- 027:0002200000022000000200000002200000022000000220000000200000002200
-- 028:0002200000022000000200000002222000022000000220000002020000020220
-- 029:0002200000022000000200000002222000022000000220000020200000202200
-- 030:0001100000011000000100000011111001011000010111000001001000100000
-- </SPRITES>

-- <MAP>
-- 000:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080969696969696969696969696969696968080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 001:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080969696969600961096009610969696968080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 002:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080969696969696969696969696969696968080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 003:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080969696969620963096209630969696968080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 004:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080969696969696969696969696969696968080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 005:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080969696969640965096409650969696968080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 006:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080969696969696969696969696969696968080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 007:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080969696969696609696967096969696968080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 008:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080969696969696969696969696969696968080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 009:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080969696969696969696969696969696968080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 010:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080969696969696969696969696969696968080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 011:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 012:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 013:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 014:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 015:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 016:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 017:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 018:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 019:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 020:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 021:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 022:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 023:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 024:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 025:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 026:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 027:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 028:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 029:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 030:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 031:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 032:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 033:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 034:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 035:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 036:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 037:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 038:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 039:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 040:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 041:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 042:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 043:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 044:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 045:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 046:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 047:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 048:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 049:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 050:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 051:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 052:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 053:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 054:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 055:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 056:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 057:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 058:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 059:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 060:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 061:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 062:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 063:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 064:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 065:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 066:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 067:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 068:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 069:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 070:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 071:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 072:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 073:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 074:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 075:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 076:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 077:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 078:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 079:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 080:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 081:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 082:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 083:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 084:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 085:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 086:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 087:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 088:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 089:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 090:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 091:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 092:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 093:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 094:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 095:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 096:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 097:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 098:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 099:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 100:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 101:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 102:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 103:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 104:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 105:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 106:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 107:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 108:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 109:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 110:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 111:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 112:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 113:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 114:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 115:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 116:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 117:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 118:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 119:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 120:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 121:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 122:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 123:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 124:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 125:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 126:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 127:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 128:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 129:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 130:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 131:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 132:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 133:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 134:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- 135:808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080968080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080808080
-- </MAP>

-- <WAVES>
-- 000:00000000ffffffff00000000ffffffff
-- 001:0123456789abcdeffedcba9876543210
-- 002:0123456789abcdef0123456789abcdef
-- </WAVES>

-- <SFX>
-- 000:000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000304000000000
-- </SFX>

-- <TRACKS>
-- 000:100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- </TRACKS>

-- <PALETTE>
-- 000:1a1c2c5d275db13e53ef7d57ffcd75a7f07038b76425717929366f3b5dc941a6f673eff7f4f4f494b0c2566c86333c57
-- </PALETTE>

