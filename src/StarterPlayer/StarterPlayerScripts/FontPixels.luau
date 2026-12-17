local Text={}
function Text.attach(label,weight)
	label.Font=if weight=="heading" then Enum.Font.GothamBold else Enum.Font.GothamMedium
	label.TextTransparency=0
end
return Text
