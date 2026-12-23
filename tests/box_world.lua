-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors
local function test(dt)
    physics("reset",0,830)
    local a=physics("add",1,0,10,0,20,10,15,0)
    local b=physics("add",1,0,30,0,20,10,15,0)
    local c=physics("add",2,85,15,0,10,15,12,0)
    physics("impulse",a,0,11,5,540,0,0)
    for i=1,math.floor(3/dt+.5) do physics("step",dt) end
    local x,y,z,yaw,roll,pitch=physics("pose",a)
    local bx,by=physics("pose",b)
    local cx,cy=physics("pose",c)
    assert(cx>90 and by<22 and math.abs(yaw)>.01)
    assert(y>9.7 and by>9.7 and cy>9.7)
    physics("remove",1)
    assert(not physics("pose",a) and physics("pose",c))
    return cx
end
assert(math.abs(test(1/60)-test(1/30))<.01)

local function tower()
    physics("reset",25,830)
    local id={}
    for k=0,5 do
        local bridge=k%2==1
        for j=0,(bridge and 2 or 3) do
            local x=bridge and (j-1)*32 or (j%2-.5)*50
            local z=bridge and 0 or (math.floor(j/2)-.5)*32
            id[#id+1]=physics("add",1,x,25+(k+.5)*27.5,z,25,13.75,16,k%2*math.pi/2)
        end
    end
    physics("structure",1,10,80,1.3,.15,10,1.1,150,.15,2.5,math.pi*50/180)
    physics("impulse",id[3],-25,38.75,16,-640,0,70)
    return id
end

local function steps(n)
    for i=1,n do physics("step",1/120) end
end
local function distance(a,b)
    local x,y,z=physics("pose",a)
    local u,v,w=physics("pose",b)
    return math.sqrt((x-u)^2+(y-v)^2+(z-w)^2)
end

-- Unloading the top before the deadline saves the other foot.
local id=tower()
steps(12)
assert(physics("state",id[1])==2)
physics("impulse",id[19],-32,176.25,0,-400,0,0)
steps(10)
assert(physics("state",id[1])==1)

-- One foot is knocked clear. Its overloaded partner fails after 150 ms.
id=tower()
local span=distance(id[2],id[21])
steps(17)
assert(physics("state",id[1])==2)
steps(1)
assert(physics("state",id[1])==4)
assert(physics("state",id[5])==0) -- nothing underneath
steps(45)
assert(physics("state",id[2])==3 and physics("state",id[21])==3)
assert(math.abs(span-distance(id[2],id[21]))<.001)
assert(physics("pose",id[21])<0)
steps(100)
assert(physics("state",id[2])==0 and physics("state",id[21])==0)
assert(math.abs(span-distance(id[2],id[21]))>1)

-- A second shot splits a moving cluster without resetting the member positions.
id=tower()
steps(45)
local x,y,z=physics("pose",id[21])
physics("impulse",id[21],x,y,z,50,0,0)
assert(physics("state",id[2])==0 and physics("pose",id[21])==x)
steps(1)
assert(physics("pose",id[21])<x)
-- Crossed beams lose balance immediately. A separate island sharing the
-- group stays anchored, even when the moving members are removed and reused.
physics("reset",0,830)
for k=0,4 do
    for side=-1,1,2 do
        local x=k%2==1 and side*30 or 0
        local z=k%2==0 and side*30 or 0
        physics("add",1,x,9+18*k,z,40,9,9,k%2*math.pi/2)
    end
end
local separate=physics("add",1,500,10,0,10,10,10,0)
physics("structure",1,4,25,1.3,.15,8,.4,240,.15,2.5,math.pi*50/180)
physics("impulse",2,0,9,30,80,0,540)
steps(1)
assert(physics("state",1)==3 and physics("state",10)==3)
assert(physics("state",separate)==1)
physics("remove",1)
assert(physics("add",2,10,10,0,10,10,10,0)==1)
steps(5)
assert(physics("state",1)==0 and physics("pose",1)==10)
print("Load redistribution, delayed failure, rigid collapse and release passed")

-- Motion watches sample fixed ticks and report once. Pure yaw is not tilt.
local function watch(y,limit)
    physics("reset",-100,0)
    local id=physics("add",1,0,y,0,5,5,5,0)
    physics("watch",id,limit,35*math.pi/180,0)
    return id
end
local h=watch(20,100)
physics("impulse",h,0,20,5,40,0,0)
physics("step",.1)
assert(not physics("crossing"))
h=watch(20,100)
physics("impulse",h,0,25,0,40,0,0)
physics("step",.1)
assert(physics("crossing")==h and not physics("crossing"))
physics("step",.1)
assert(not physics("crossing"))
h=watch(0,1)
physics("step",.01)
assert(not physics("crossing"))
physics("impulse",h,0,0,0,0,-1,0)
physics("step",.01)
assert(physics("crossing")==h)
