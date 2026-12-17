local FenceLayout = {}

local function cross(a,b)
	return a.X*b.Z-a.Z*b.X
end

local function intersection(anchor, neighbor)
	local tangent=anchor.CFrame.RightVector
	local other=neighbor.CFrame.RightVector
	local determinant=cross(tangent,other)
	if math.abs(determinant)<.025 then return nil end
	return cross(neighbor.Position-anchor.Position,other)/determinant
end

function FenceLayout.measure(folder,defaultWidth)
	local ring={}
	local center=Vector3.zero
	for _,anchor in folder:GetChildren() do
		if anchor:IsA("BasePart") and (anchor.Name=="Gate" or anchor.Name=="Fence") then
			table.insert(ring,anchor)
			center += anchor.Position
		end
	end
	local measurements={}
	if #ring<3 then return measurements end
	center /= #ring
	table.sort(ring,function(a,b)
		local left,right=a.Position-center,b.Position-center
		return math.atan2(left.Z,left.X)<math.atan2(right.Z,right.X)
	end)
	for i,anchor in ring do
		if anchor.Name~="Fence" then continue end
		local half=defaultWidth*anchor.Size.X/2
		local lower,upper=-half,half
		for _,index in {(i-2)%#ring+1,i%#ring+1} do
			local joint=intersection(anchor,ring[index])
			if joint and math.abs(joint)>half*.55 and math.abs(joint)<half*1.95 then
				lower=math.min(lower,joint-.42)
				upper=math.max(upper,joint+.42)
			end
		end
		measurements[anchor]={cf=anchor.CFrame*CFrame.new((upper+lower)/2,0,0),width=upper-lower}
	end
	return measurements
end

return FenceLayout
