__Clay__currentContext : *Clay_Context;
__Clay__debugViewHighlightColor := Clay_Color.{168, 66, 28, 100};
__Clay__defaultMaxElementCount : int32_t = 8192;
__Clay__defaultMaxMeasureTextWordCacheCount :int32_t= 16384;
__Clay__DebugView_ScrollViewItemLayoutConfig : Clay_LayoutConfig;
__Clay__debugViewWidth : uint32_t = 400;
__Clay__DebugView_TextNameConfig := Clay_TextElementConfig.{textColor = .{238, 226, 231, 255}, fontSize = 16, wrapMode = .CLAY_TEXT_WRAP_NONE};

Clay__QueryScrollOffset : (elementId : uint32_t, userData : *void) -> (Clay_Vector2) #c_call = null;


CLAY__DEBUGVIEW_COLOR_1 :: Clay_Color.{58, 56, 52, 255};
CLAY__DEBUGVIEW_COLOR_2 :: Clay_Color.{62, 60, 58, 255};
CLAY__DEBUGVIEW_COLOR_3 :: Clay_Color.{141, 133, 135, 255};
CLAY__DEBUGVIEW_COLOR_4 :: Clay_Color.{238, 226, 231, 255};
CLAY__DEBUGVIEW_COLOR_SELECTED_ROW :: Clay_Color.{102, 80, 78, 255};
CLAY__DEBUGVIEW_ROW_HEIGHT :: 30;
CLAY__DEBUGVIEW_OUTER_PADDING :: 10;
CLAY__DEBUGVIEW_INDENT_WIDTH :: 16;

CLAY_WASM :: false;

CLAY_LAYOUT_DEFAULT : Clay_LayoutConfig : .{};

UINT32_MAX :: U32_MAX;
SIZE_MAX :: U64_MAX;
CLAY__MAXFLOAT :: FLOAT32_MAX;
NULL :: null;

CLAY__MIN :: min;
CLAY__MAX :: max;
CLAY__LERP :: (from, to, mix) => from + (to - from) * mix;

CLAY__EPSILON :float: 0.01;
