CLAY_AUTO_ID :: (config : Code, body : Code, cc := #caller_code) #expand {
    Clay__OpenElement();
    defer Clay__CloseElement(); 
    Clay__ConfigureOpenElement(#insert,scope(cc) config);

    #insert,scope(cc) body;
}

CLAY_TEXT :: (text : Clay_String, textConfig : Clay_TextElementConfig) {
	Clay__OpenTextElement(text, textConfig);
}

CLAY :: (id : Clay_ElementId, config_code : Code, body : Code, cc := #caller_code) #expand {
    Clay__OpenElementWithId(id);
    defer Clay__CloseElement();
    Clay__ConfigureOpenElement(#insert,scope(cc) config_code);

    #insert,scope(cc) body;
}

CLAY_BORDER_OUTSIDE :: (widthValue : uint16_t) -> Clay_BorderWidth { return .{widthValue, widthValue, widthValue, widthValue, 0}; }
CLAY_BORDER_ALL :: (widthValue) => Clay_BorderWidth.{xx widthValue, xx widthValue, xx widthValue, xx widthValue, xx widthValue};
CLAY_CORNER_RADIUS :: (radius : float) -> Clay_CornerRadius { return .{radius, radius, radius, radius}; }
CLAY_PADDING_ALL :: (padding) => Clay_Padding.{xx padding, xx padding, xx padding, xx padding};
CLAY_SIZING_FIT :: (_min := 0.0, _max := 0.0) -> Clay_SizingAxis { return .{size = .{minMax = .{min = _min, max = _max} }, type = .CLAY__SIZING_TYPE_FIT}; }
CLAY_SIZING_GROW :: (_min := 0.0, _max := 0.0) -> Clay_SizingAxis { return .{size = .{minMax = .{min = _min, max = _max}}, type = .CLAY__SIZING_TYPE_GROW}; }
CLAY_SIZING_FIXED :: (fixedSize : float) -> Clay_SizingAxis { return .{size = .{minMax = .{fixedSize, fixedSize}}, type = .CLAY__SIZING_TYPE_FIXED}; }
CLAY_SIZING_PERCENT :: (percentOfParent : float) -> Clay_SizingAxis { return .{size = .{percent = percentOfParent}, type = .CLAY__SIZING_TYPE_PERCENT}; }


CLAY_ID :: (label) => CLAY_SID(CLAY_STRING(label));
CLAY_SID :: (label) => Clay__HashString(label, 0);

CLAY_IDI :: (label : string, index : uint32_t) -> Clay_ElementId { return CLAY_SIDI(CLAY_STRING(label), index); }
CLAY_SIDI :: (label : Clay_String, index : uint32_t) -> Clay_ElementId { return  Clay__HashStringWithOffset(label, index, 0); }

CLAY_ID_LOCAL :: (label) => CLAY_SID_LOCAL(CLAY_STRING(label));
CLAY_SID_LOCAL :: (label) => Clay__HashString(label, Clay_GetOpenElementId());

