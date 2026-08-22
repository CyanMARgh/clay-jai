char :: u8;

uint8_t :: u8;
uint16_t :: u16;
uint32_t :: u32;
uint64_t :: u64;

int16_t :: s16;
int32_t :: s32;

size_t :: u64;
uintptr_t :: u64;

Clay_Vector2 :: Vector2;

CLAY__NULL :: null;

Clay_BoundingBox :: struct {
    x, y, width, height : float;
}

Clay_Dimensions :: struct {
    width, height : float;
}

Clay_Color :: struct {
    r, g, b, a : float;
}

Clay_CornerRadius :: struct {
    topLeft : float;
    topRight : float;
    bottomLeft : float;
    bottomRight : float;
}

Clay_BorderRenderData :: struct {
    // Controls a shared color for all this element's borders.
    // Conventionally represented as 0-255 for each channel, but interpretation is up to the renderer.
    color : Clay_Color;
    // Specifies the "radius", or corner rounding of this border element.
    // The rounding is determined by drawing a circle inset into the element corner by (radius, radius) pixels.
    cornerRadius : Clay_CornerRadius;
    // Controls individual border side widths.
    width : Clay_BorderWidth;
}

Clay_OverlayColorRenderData :: struct {
    color : Clay_Color;
}

Clay_ImageRenderData :: struct {
    // The tint color for this image. Note that the default value is 0,0,0,0 and should likely be interpreted
    // as "untinted".
    // Conventionally represented as 0-255 for each channel, but interpretation is up to the renderer.
    backgroundColor : Clay_Color;
    // Controls the "radius", or corner rounding of this image.
    // The rounding is determined by drawing a circle inset into the element corner by (radius, radius) pixels.
    cornerRadius : Clay_CornerRadius;
    // A pointer transparently passed through from the original element definition, typically used to represent image data.
    imageData : *void;
}

Clay_CustomRenderData :: struct {
    // Passed through from .backgroundColor in the original element declaration.
    // Conventionally represented as 0-255 for each channel, but interpretation is up to the renderer.
    backgroundColor : Clay_Color;
    // Controls the "radius", or corner rounding of this custom element.
    // The rounding is determined by drawing a circle inset into the element corner by (radius, radius) pixels.
    cornerRadius : Clay_CornerRadius;
    // A pointer transparently passed through from the original element definition.
    customData : *void;
}

Clay_ClipRenderData :: struct {
    horizontal : bool;
    vertical : bool;
}

Clay_BorderWidth :: struct {
    left : uint16_t;
    right : uint16_t;
    top : uint16_t;
    bottom : uint16_t;
    // Creates borders between each child element, depending on the .layoutDirection.
    // e.g. for LEFT_TO_RIGHT, borders will be vertical lines, and for TOP_TO_BOTTOM borders will be horizontal lines.
    // .betweenChildren borders will result in individual RECTANGLE render commands being generated.
    betweenChildren : uint16_t;
}




Clay_RenderCommandType :: enum u8 {
    // This command type should be skipped.
    CLAY_RENDER_COMMAND_TYPE_NONE;
    // The renderer should draw a solid color rectangle.
    CLAY_RENDER_COMMAND_TYPE_RECTANGLE;
    // The renderer should draw a colored border inset into the bounding box.
    CLAY_RENDER_COMMAND_TYPE_BORDER;
    // The renderer should draw text.
    CLAY_RENDER_COMMAND_TYPE_TEXT;
    // The renderer should draw an image.
    CLAY_RENDER_COMMAND_TYPE_IMAGE;
    // The renderer should begin clipping all future draw commands, only rendering content that falls within the provided boundingBox.
    CLAY_RENDER_COMMAND_TYPE_SCISSOR_START;
    // The renderer should finish any previously active clipping, and begin rendering elements in full again.
    CLAY_RENDER_COMMAND_TYPE_SCISSOR_END;
    // The renderer should begin performing a "color overlay" on all subsequent render commands until disabled again.
    CLAY_RENDER_COMMAND_TYPE_OVERLAY_COLOR_START;
    // The renderer should disable any previously active "color overlay" and render elements with their standard colors again.
    CLAY_RENDER_COMMAND_TYPE_OVERLAY_COLOR_END;
    // The renderer should provide a custom implementation for handling this render command based on its .customData
    CLAY_RENDER_COMMAND_TYPE_CUSTOM;
}


Clay_RectangleRenderData :: struct {
    // The solid background color to fill this rectangle with. Conventionally represented as 0-255 for each channel, but interpretation is up to the renderer.
    backgroundColor : Clay_Color;
    // Controls the "radius", or corner rounding of elements, including rectangles, borders and images.
    // The rounding is determined by drawing a circle inset into the element corner by (radius, radius) pixels.
    cornerRadius : Clay_CornerRadius;
}

Clay_TextRenderData :: struct {
    // A string slice containing the text to be rendered.
    // Note: this is not guaranteed to be null terminated.
    stringContents : Clay_StringSlice;
    // Conventionally represented as 0-255 for each channel, but interpretation is up to the renderer.
    textColor : Clay_Color;
    // An integer representing the font to use to render this text, transparently passed through from the text declaration.
    fontId : uint16_t;
    fontSize : uint16_t;
    // Specifies the extra whitespace gap in pixels between each character.
    letterSpacing : uint16_t;
    // The height of the bounding box for this line of text.
    lineHeight : uint16_t;
}


Clay_RenderData :: union {
    // Render command data when commandType == CLAY_RENDER_COMMAND_TYPE_RECTANGLE
    rectangle : Clay_RectangleRenderData;
    // Render command data when commandType == CLAY_RENDER_COMMAND_TYPE_TEXT
    text : Clay_TextRenderData;
    // Render command data when commandType == CLAY_RENDER_COMMAND_TYPE_IMAGE
    image : Clay_ImageRenderData;
    // Render command data when commandType == CLAY_RENDER_COMMAND_TYPE_CUSTOM
    custom : Clay_CustomRenderData;
    // Render command data when commandType == CLAY_RENDER_COMMAND_TYPE_BORDER
    border : Clay_BorderRenderData;
    // Render command data when commandType == CLAY_RENDER_COMMAND_TYPE_SCISSOR_START|END
    clip : Clay_ClipRenderData;
    // Render command data when commandType == CLAY_RENDER_COMMAND_TYPE_OVERLAY_COLOR_START|END
    overlayColor : Clay_OverlayColorRenderData;
}

Clay_RenderCommand :: struct {
    // A rectangular box that fully encloses this UI element, with the position relative to the root of the layout.
    boundingBox : Clay_BoundingBox;
    // A struct union containing data specific to this command's commandType.
    renderData : Clay_RenderData;
    // A pointer transparently passed through from the original element declaration.
    userData : *void;
    // The id of this element, transparently passed through from the original element declaration.
    id : uint32_t;
    // The z order required for drawing this command correctly.
    // Note: the render command array is already sorted in ascending order, and will produce correct results if drawn in naive order.
    // This field is intended for use in batching renderers for improved performance.
    zIndex : int16_t;
    // Specifies how to handle rendering of this command.
    // CLAY_RENDER_COMMAND_TYPE_RECTANGLE - The renderer should draw a solid color rectangle.
    // CLAY_RENDER_COMMAND_TYPE_BORDER - The renderer should draw a colored border inset into the bounding box.
    // CLAY_RENDER_COMMAND_TYPE_TEXT - The renderer should draw text.
    // CLAY_RENDER_COMMAND_TYPE_IMAGE - The renderer should draw an image.
    // CLAY_RENDER_COMMAND_TYPE_SCISSOR_START - The renderer should begin clipping all future draw commands, only rendering content that falls within the provided boundingBox.
    // CLAY_RENDER_COMMAND_TYPE_SCISSOR_END - The renderer should finish any previously active clipping, and begin rendering elements in full again.
    // CLAY_RENDER_COMMAND_TYPE_CUSTOM - The renderer should provide a custom implementation for handling this render command based on its .customData
    commandType : Clay_RenderCommandType;
}

Clay_String :: struct {
    // Set this boolean to true if the char* data underlying this string will live for the entire lifetime of the program.
    // This will automatically be set for strings created with CLAY_STRING, as the macro requires a string literal.
    isStaticallyAllocated : bool;
    length : int32_t;
    // The underlying character memory. Note: this will not be copied and will not extend the lifetime of the underlying memory.
    chars : *char;
}

Clay_StringSlice :: struct {
    length : int32_t;
    chars : *u8;
    baseChars : *u8; // The source string / char* that this slice was derived from
}

CLAY_STRING :: (s) => Clay_String.{isStaticallyAllocated = true, length = xx s.count, chars = s.data};
// #define CLAY_STRING(string) (CLAY__INIT(Clay_String) { .isStaticallyAllocated = true, .length = CLAY__STRING_LENGTH(CLAY__ENSURE_STRING_LITERAL(string)), .chars = (string) })

to_jai_string :: (s : Clay_String) -> string {
    return .{count = s.length, data = s.chars};
}

to_jai_string :: (s : Clay_StringSlice) -> string {
    return .{count = s.length, data = s.chars};
}

Clay_ElementId :: struct {
    id : uint32_t; // The resulting hash generated from the other fields.
    offset : uint32_t; // A numerical offset applied after computing the hash from stringId.
    baseId : uint32_t; // A base hash value to start from, for example the parent element ID is used when calculating CLAY_ID_LOCAL().
    stringId : Clay_String; // The string id to hash.
}


Clay_LayoutAlignmentX :: enum u8 {
    // (Default) Aligns child elements to the left hand side of this element, offset by padding.width.left
    CLAY_ALIGN_X_LEFT;
    // Aligns child elements to the right hand side of this element, offset by padding.width.right
    CLAY_ALIGN_X_RIGHT;
    // Aligns child elements horizontally to the center of this element
    CLAY_ALIGN_X_CENTER;
}

// Controls the alignment along the y axis (vertical) of child elements.
Clay_LayoutAlignmentY :: enum u8 {
    // (Default) Aligns child elements to the top of this element, offset by padding.width.top
    CLAY_ALIGN_Y_TOP;
    // Aligns child elements to the bottom of this element, offset by padding.width.bottom
    CLAY_ALIGN_Y_BOTTOM;
    // Aligns child elements vertically to the center of this element
    CLAY_ALIGN_Y_CENTER;
}

Clay_LayoutDirection :: enum u8 {
    // (Default) Lays out child elements from left to right with increasing x.
    CLAY_LEFT_TO_RIGHT;
    // Lays out child elements from top to bottom with increasing y.
    CLAY_TOP_TO_BOTTOM;
}

Clay_Padding :: struct {
    left : uint16_t;
    right : uint16_t;
    top : uint16_t;
    bottom : uint16_t;
}

Clay__SizingType :: enum u8 {
    // (default) Wraps tightly to the size of the element's contents.
    CLAY__SIZING_TYPE_FIT;
    // Expands along this axis to fill available space in the parent element, sharing it with other GROW elements.
    CLAY__SIZING_TYPE_GROW;
    // Expects 0-1 range. Clamps the axis size to a percent of the parent container's axis size minus padding and child gaps.
    CLAY__SIZING_TYPE_PERCENT;
    // Clamps the axis size to an exact size in pixels.
    CLAY__SIZING_TYPE_FIXED;
}

Clay_ChildAlignment :: struct {
    x : Clay_LayoutAlignmentX; // Controls alignment of children along the x axis.
    y : Clay_LayoutAlignmentY; // Controls alignment of children along the y axis.
}

Clay_SizingMinMax :: struct {
    min : float; // The smallest final size of the element on this axis will be this value in pixels.
    max : float; // The largest final size of the element on this axis will be this value in pixels.
}

// Controls the sizing of this element along one axis inside its parent container.
Clay_SizingAxis :: struct {
    size : union {;
        minMax : Clay_SizingMinMax; // Controls the minimum and maximum size in pixels that this element is allowed to grow or shrink to, overriding sizing types such as FIT or GROW.
        percent : float; // Expects 0-1 range. Clamps the axis size to a percent of the parent container's axis size minus padding and child gaps.
    }
    type : Clay__SizingType; // Controls how the element takes up space inside its parent container.
}

// Controls the sizing of this element along one axis inside its parent container.
Clay_Sizing :: struct {
    width : Clay_SizingAxis; // Controls the width sizing of the element, along the x axis.
    height : Clay_SizingAxis;  // Controls the height sizing of the element, along the y axis.
}

Clay_LayoutConfig :: struct {
    sizing : Clay_Sizing; // Controls the sizing of this element inside it's parent container, including FIT, GROW, PERCENT and FIXED sizing.
    padding : Clay_Padding; // Controls "padding" in pixels, which is a gap between the bounding box of this element and where its children will be placed.
    childGap : uint16_t; // Controls the gap in pixels between child elements along the layout axis (horizontal gap for LEFT_TO_RIGHT, vertical gap for TOP_TO_BOTTOM).
    childAlignment : Clay_ChildAlignment; // Controls how child elements are aligned on each axis.
    layoutDirection : Clay_LayoutDirection; // Controls the direction in which child elements will be automatically laid out.
}

Clay_Arena :: struct {
    nextAllocation : uintptr_t;
    capacity : size_t;
    memory : *char;
}

Clay_ErrorType :: enum u8 {
    // A text measurement function wasn't provided using Clay_SetMeasureTextFunction(), or the provided function was null.
    CLAY_ERROR_TYPE_TEXT_MEASUREMENT_FUNCTION_NOT_PROVIDED;
    // Clay attempted to allocate its internal data structures but ran out of space.
    // The arena passed to Clay_Initialize was created with a capacity smaller than that required by Clay_MinMemorySize().
    CLAY_ERROR_TYPE_ARENA_CAPACITY_EXCEEDED;
    // Clay ran out of capacity in its internal array for storing elements. This limit can be increased with Clay_SetMaxElementCount().
    CLAY_ERROR_TYPE_ELEMENTS_CAPACITY_EXCEEDED;
    // Clay ran out of capacity in its internal array for storing elements. This limit can be increased with Clay_SetMaxMeasureTextCacheWordCount().
    CLAY_ERROR_TYPE_TEXT_MEASUREMENT_CAPACITY_EXCEEDED;
    // Two elements were declared with exactly the same ID within one layout.
    CLAY_ERROR_TYPE_DUPLICATE_ID;
    // A floating element was declared using CLAY_ATTACH_TO_ELEMENT_ID and either an invalid .parentId was provided or no element with the provided .parentId was found.
    CLAY_ERROR_TYPE_FLOATING_CONTAINER_PARENT_NOT_FOUND;
    // An element was declared that using CLAY_SIZING_PERCENT but the percentage value was over 1. Percentage values are expected to be in the 0-1 range.
    CLAY_ERROR_TYPE_PERCENTAGE_OVER_1;
    // Clay encountered an internal error. It would be wonderful if you could report this so we can fix it!
    CLAY_ERROR_TYPE_INTERNAL_ERROR;
    // Clay__OpenElement was called more times than Clay__CloseElement, so there were still remaining open elements when the layout ended.
    CLAY_ERROR_TYPE_UNBALANCED_OPEN_CLOSE;
    CLAY_ERROR_TYPE_HASH_MAP_CAPACITY_EXCEEDED;
}

// Data to identify the error that clay has encountered.
Clay_ErrorData :: struct {
    // Represents the type of error clay encountered while computing layout.
    // CLAY_ERROR_TYPE_TEXT_MEASUREMENT_FUNCTION_NOT_PROVIDED - A text measurement function wasn't provided using Clay_SetMeasureTextFunction(), or the provided function was null.
    // CLAY_ERROR_TYPE_ARENA_CAPACITY_EXCEEDED - Clay attempted to allocate its internal data structures but ran out of space. The arena passed to Clay_Initialize was created with a capacity smaller than that required by Clay_MinMemorySize().
    // CLAY_ERROR_TYPE_ELEMENTS_CAPACITY_EXCEEDED - Clay ran out of capacity in its internal array for storing elements. This limit can be increased with Clay_SetMaxElementCount().
    // CLAY_ERROR_TYPE_TEXT_MEASUREMENT_CAPACITY_EXCEEDED - Clay ran out of capacity in its internal array for storing elements. This limit can be increased with Clay_SetMaxMeasureTextCacheWordCount().
    // CLAY_ERROR_TYPE_DUPLICATE_ID - Two elements were declared with exactly the same ID within one layout.
    // CLAY_ERROR_TYPE_FLOATING_CONTAINER_PARENT_NOT_FOUND - A floating element was declared using CLAY_ATTACH_TO_ELEMENT_ID and either an invalid .parentId was provided or no element with the provided .parentId was found.
    // CLAY_ERROR_TYPE_PERCENTAGE_OVER_1 - An element was declared that using CLAY_SIZING_PERCENT but the percentage value was over 1. Percentage values are expected to be in the 0-1 range.
    // CLAY_ERROR_TYPE_INTERNAL_ERROR - Clay encountered an internal error. It would be wonderful if you could report this so we can fix it!
    // CLAY_ERROR_TYPE_UNBALANCED_OPEN_CLOSE - Clay__OpenElement was called more times than Clay__CloseElement, so there were still remaining open elements when the layout ended.
    // CLAY_ERROR_TYPE_HASH_MAP_CAPACITY_EXCEEDED - Clay ran out of capacity in its internal hash map for storing element IDs -> elements. This limit can be increased with Clay_SetMaxElementCount().
    errorType : Clay_ErrorType;
    // A string containing human-readable error text that explains the error in more detail.
    errorText : Clay_String;
    // A transparent pointer passed through from when the error handler was first provided.
    userData : *void;
}

Clay_AspectRatioElementConfig :: struct {
    aspectRatio : float; // A float representing the target "Aspect ratio" for an element, which is its final width divided by its final height.
}

Clay_ImageElementConfig :: struct {
    imageData : *void; // A transparent pointer used to pass image data through to the renderer.
}

Clay_FloatingAttachPointType :: enum u8 {
    CLAY_ATTACH_POINT_LEFT_TOP;
    CLAY_ATTACH_POINT_LEFT_CENTER;
    CLAY_ATTACH_POINT_LEFT_BOTTOM;
    CLAY_ATTACH_POINT_CENTER_TOP;
    CLAY_ATTACH_POINT_CENTER_CENTER;
    CLAY_ATTACH_POINT_CENTER_BOTTOM;
    CLAY_ATTACH_POINT_RIGHT_TOP;
    CLAY_ATTACH_POINT_RIGHT_CENTER;
    CLAY_ATTACH_POINT_RIGHT_BOTTOM;
}

Clay_FloatingAttachPoints :: struct {
    element : Clay_FloatingAttachPointType; // Controls the origin point on a floating element that attaches to its parent.
    parent : Clay_FloatingAttachPointType; // Controls the origin point on the parent element that the floating element attaches to.
}

Clay_PointerCaptureMode :: enum u8 {
    // (default) "Capture" the pointer event and don't allow events like hover and click to pass through to elements underneath.
    CLAY_POINTER_CAPTURE_MODE_CAPTURE;
    //    CLAY_POINTER_CAPTURE_MODE_PARENT, TODO pass pointer through to attached parent
    // Transparently pass through pointer events like hover and click to elements underneath the floating element.
    CLAY_POINTER_CAPTURE_MODE_PASSTHROUGH;
}

Clay_FloatingAttachToElement :: enum u8 {
    // (default) Disables floating for this element.
    CLAY_ATTACH_TO_NONE;
    // Attaches this floating element to its parent, positioned based on the .attachPoints and .offset fields.
    CLAY_ATTACH_TO_PARENT;
    // Attaches this floating element to an element with a specific ID, specified with the .parentId field. positioned based on the .attachPoints and .offset fields.
    CLAY_ATTACH_TO_ELEMENT_WITH_ID;
    // Attaches this floating element to the root of the layout, which combined with the .offset field provides functionality similar to "absolute positioning".
    CLAY_ATTACH_TO_ROOT;
}

Clay_FloatingClipToElement :: enum u8 {
    // (default) - The floating element does not inherit clipping.
    CLAY_CLIP_TO_NONE;
    // The floating element is clipped to the same clipping rectangle as the element it's attached to.
    CLAY_CLIP_TO_ATTACHED_PARENT;
}

Clay_FloatingElementConfig :: struct {
    // Offsets this floating element by the provided x,y coordinates from its attachPoints.
    offset : Clay_Vector2;
    // Expands the boundaries of the outer floating element without affecting its children.
    expand : Clay_Dimensions;
    // When used in conjunction with .attachTo = CLAY_ATTACH_TO_ELEMENT_WITH_ID, attaches this floating element to the element in the hierarchy with the provided ID.
    // Hint: attach the ID to the other element with .id = CLAY_ID("yourId"), and specify the id the same way, with .parentId = CLAY_ID("yourId").id
    parentId : uint32_t;
    // Controls the z index of this floating element and all its children. Floating elements are sorted in ascending z order before output.
    // zIndex is also passed to the renderer for all elements contained within this floating element.
    zIndex : int16_t;
    // Controls how mouse pointer events like hover and click are captured or passed through to elements underneath / behind a floating element.
    // Enum is of the form CLAY_ATTACH_POINT_foo_bar. See Clay_FloatingAttachPoints for more details.
    // Note: see <img src="https://github.com/user-attachments/assets/b8c6dfaa-c1b1-41a4-be55-013473e4a6ce />
    // and <img src="https://github.com/user-attachments/assets/ebe75e0d-1904-46b0-982d-418f929d1516 /> for a visual explanation.
    attachPoints : Clay_FloatingAttachPoints;
    // Controls how mouse pointer events like hover and click are captured or passed through to elements underneath a floating element.
    // CLAY_POINTER_CAPTURE_MODE_CAPTURE (default) - "Capture" the pointer event and don't allow events like hover and click to pass through to elements underneath.
    // CLAY_POINTER_CAPTURE_MODE_PASSTHROUGH - Transparently pass through pointer events like hover and click to elements underneath the floating element.
    pointerCaptureMode : Clay_PointerCaptureMode;
    // Controls which element a floating element is "attached" to (i.e. relative offset from).
    // CLAY_ATTACH_TO_NONE (default) - Disables floating for this element.
    // CLAY_ATTACH_TO_PARENT - Attaches this floating element to its parent, positioned based on the .attachPoints and .offset fields.
    // CLAY_ATTACH_TO_ELEMENT_WITH_ID - Attaches this floating element to an element with a specific ID, specified with the .parentId field. positioned based on the .attachPoints and .offset fields.
    // CLAY_ATTACH_TO_ROOT - Attaches this floating element to the root of the layout, which combined with the .offset field provides functionality similar to "absolute positioning".
    attachTo : Clay_FloatingAttachToElement;
    // Controls whether or not a floating element is clipped to the same clipping rectangle as the element it's attached to.
    // CLAY_CLIP_TO_NONE (default) - The floating element does not inherit clipping.
    // CLAY_CLIP_TO_ATTACHED_PARENT - The floating element is clipped to the same clipping rectangle as the element it's attached to.
    clipTo : Clay_FloatingClipToElement;
}

Clay_CustomElementConfig :: struct {
    // A transparent pointer through which you can pass custom data to the renderer.
    // Generates CUSTOM render commands.
    customData : *void;
}

Clay_ClipElementConfig :: struct {
    horizontal : bool; // Clip overflowing elements on the X axis.
    vertical : bool; // Clip overflowing elements on the Y axis.
    childOffset : Clay_Vector2; // Offsets the x,y positions of all child elements. Used primarily for scrolling containers.
}

Clay_BorderElementConfig :: struct {
    color : Clay_Color; // Controls the color of all borders with width > 0. Conventionally represented as 0-255, but interpretation is up to the renderer.
    width : Clay_BorderWidth; // Controls the widths of individual borders. At least one of these should be > 0 for a BORDER render command to be generated.
}

Clay_TransitionProperty :: enum s32 {
    CLAY_TRANSITION_PROPERTY_NONE :: 0;
    CLAY_TRANSITION_PROPERTY_X :: 1;
    CLAY_TRANSITION_PROPERTY_Y :: 2;
    CLAY_TRANSITION_PROPERTY_POSITION :: CLAY_TRANSITION_PROPERTY_X | CLAY_TRANSITION_PROPERTY_Y;
    CLAY_TRANSITION_PROPERTY_WIDTH :: 4;
    CLAY_TRANSITION_PROPERTY_HEIGHT :: 8;
    CLAY_TRANSITION_PROPERTY_DIMENSIONS :: CLAY_TRANSITION_PROPERTY_WIDTH | CLAY_TRANSITION_PROPERTY_HEIGHT;
    CLAY_TRANSITION_PROPERTY_BOUNDING_BOX :: CLAY_TRANSITION_PROPERTY_POSITION | CLAY_TRANSITION_PROPERTY_DIMENSIONS;
    CLAY_TRANSITION_PROPERTY_BACKGROUND_COLOR :: 16;
    CLAY_TRANSITION_PROPERTY_OVERLAY_COLOR :: 32;
    CLAY_TRANSITION_PROPERTY_CORNER_RADIUS :: 64;
    CLAY_TRANSITION_PROPERTY_BORDER_COLOR :: 128;
    CLAY_TRANSITION_PROPERTY_BORDER_WIDTH :: 256;
    CLAY_TRANSITION_PROPERTY_BORDER :: CLAY_TRANSITION_PROPERTY_BORDER_COLOR | CLAY_TRANSITION_PROPERTY_BORDER_WIDTH;
}

Clay_TransitionData :: struct {
    boundingBox : Clay_BoundingBox;
    backgroundColor : Clay_Color;
    overlayColor : Clay_Color;
    borderColor : Clay_Color;
    borderWidth : Clay_BorderWidth;
}

//							 suspicious
Clay_TransitionState :: enum s32 {
    CLAY_TRANSITION_STATE_IDLE;
    CLAY_TRANSITION_STATE_ENTERING;
    CLAY_TRANSITION_STATE_TRANSITIONING;
    CLAY_TRANSITION_STATE_EXITING;
}

Clay_TransitionCallbackArguments :: struct {
    transitionState : Clay_TransitionState;
    initial : Clay_TransitionData;
    current : *Clay_TransitionData;
    target : Clay_TransitionData;
    elapsedTime : float;
    duration : float;
    properties : Clay_TransitionProperty;
}

Clay_TransitionInteractionHandlingType :: enum u8 {
    CLAY_TRANSITION_DISABLE_INTERACTIONS_WHILE_TRANSITIONING_POSITION;
    CLAY_TRANSITION_ALLOW_INTERACTIONS_WHILE_TRANSITIONING_POSITION;
}

Clay_TransitionEnterTriggerType :: enum u8 {
    CLAY_TRANSITION_ENTER_SKIP_ON_FIRST_PARENT_FRAME;
    CLAY_TRANSITION_ENTER_TRIGGER_ON_FIRST_PARENT_FRAME;
}

Clay_TransitionExitTriggerType :: enum u8 {
    CLAY_TRANSITION_EXIT_SKIP_WHEN_PARENT_EXITS;
    CLAY_TRANSITION_EXIT_TRIGGER_WHEN_PARENT_EXITS;
}

Clay_ExitTransitionSiblingOrdering :: enum u8 {
    CLAY_EXIT_TRANSITION_ORDERING_UNDERNEATH_SIBLINGS;
    CLAY_EXIT_TRANSITION_ORDERING_NATURAL_ORDER;
    CLAY_EXIT_TRANSITION_ORDERING_ABOVE_SIBLINGS;
}


Clay_TransitionElementConfig :: struct {
    handler : (arguments : Clay_TransitionCallbackArguments) -> bool #c_call;
    duration : float;
    properties : Clay_TransitionProperty;
    interactionHandling : Clay_TransitionInteractionHandlingType;
    enter : struct {
        setInitialState : (targetState : Clay_TransitionData, properties : Clay_TransitionProperty) -> Clay_TransitionData #c_call;
        trigger : Clay_TransitionEnterTriggerType;
    }
    exit : struct {
        setFinalState : (initialState : Clay_TransitionData, properties : Clay_TransitionProperty) -> Clay_TransitionData #c_call;
        trigger : Clay_TransitionExitTriggerType;
        siblingOrdering : Clay_ExitTransitionSiblingOrdering;
    }
}


Clay_ElementDeclaration :: struct {
    // Controls various settings that affect the size and position of an element, as well as the sizes and positions of any child elements.
    layout : Clay_LayoutConfig;
    // Controls the background color of the resulting element.
    // By convention specified as 0-255, but interpretation is up to the renderer.
    // If no other config is specified, .backgroundColor will generate a RECTANGLE render command, otherwise it will be passed as a property to IMAGE or CUSTOM render commands.
    backgroundColor : Clay_Color;
    // Perform an image editing style "Color Overlay" on this element and all its children, equivalent to
    // glsl mix(elementColor, overlayColor.rgb, overlayColor.a)
    overlayColor : Clay_Color;
    // Controls the "radius", or corner rounding of elements, including rectangles, borders and images.
    cornerRadius : Clay_CornerRadius;
    // Controls settings related to aspect ratio scaling.
    aspectRatio : Clay_AspectRatioElementConfig;
    // Controls settings related to image elements.
    image : Clay_ImageElementConfig;
    // Controls whether and how an element "floats", which means it layers over the top of other elements in z order, and doesn't affect the position and size of siblings or parent elements.
    // Note: in order to activate floating, .floating.attachTo must be set to something other than the default value.
    floating : Clay_FloatingElementConfig;
    // Used to create CUSTOM render commands, usually to render element types not supported by Clay.
    custom : Clay_CustomElementConfig;
    // Controls whether an element should clip its contents, as well as providing child x,y offset configuration for scrolling.
    clip : Clay_ClipElementConfig;
    // Controls settings related to element borders, and will generate BORDER render commands.
    border : Clay_BorderElementConfig;
    transition : Clay_TransitionElementConfig;
    // A pointer that will be transparently passed through to resulting render commands.
    userData : *void;
}


Clay_ErrorHandler :: struct {
    // A user provided function to call when Clay encounters an error during layout.
    errorHandlerFunction : (errorText : Clay_ErrorData) -> void #c_call;
    // A pointer that will be transparently passed through to the error handler when it is called.
    userData : *void;
}

Clay_TextElementConfigWrapMode :: enum u8 {
    // (default) breaks on whitespace characters.
    CLAY_TEXT_WRAP_WORDS;
    // Don't break on space characters, only on newlines.
    CLAY_TEXT_WRAP_NEWLINES;
    // Disable text wrapping entirely.
    CLAY_TEXT_WRAP_NONE;
}

Clay_TextAlignment :: enum u8 {
    // (default) Horizontally aligns wrapped lines of text to the left hand side of their bounding box.
    CLAY_TEXT_ALIGN_LEFT;
    // Horizontally aligns wrapped lines of text to the center of their bounding box.
    CLAY_TEXT_ALIGN_CENTER;
    // Horizontally aligns wrapped lines of text to the right hand side of their bounding box.
    CLAY_TEXT_ALIGN_RIGHT;
}

Clay_TextElementConfig :: struct {
    // A pointer that will be transparently passed through to the resulting render command.
    userData : *void;
    // The RGBA color of the font to render, conventionally specified as 0-255.
    textColor : Clay_Color;
    // An integer transparently passed to Clay_MeasureText to identify the font to use.
    // The debug view will pass fontId = 0 for its internal text.
    fontId : uint16_t;
    // Controls the size of the font. Handled by the function provided to Clay_MeasureText.
    fontSize : uint16_t;
    // Controls extra horizontal spacing between characters. Handled by the function provided to Clay_MeasureText.
    letterSpacing : uint16_t;
    // Controls additional vertical space between wrapped lines of text.
    lineHeight : uint16_t;
    // Controls how text "wraps", that is how it is broken into multiple lines when there is insufficient horizontal space.
    // CLAY_TEXT_WRAP_WORDS (default) breaks on whitespace characters.
    // CLAY_TEXT_WRAP_NEWLINES doesn't break on space characters, only on newlines.
    // CLAY_TEXT_WRAP_NONE disables wrapping entirely.
    wrapMode : Clay_TextElementConfigWrapMode;
    // Controls how wrapped lines of text are horizontally aligned within the outer text bounding box.
    // CLAY_TEXT_ALIGN_LEFT (default) - Horizontally aligns wrapped lines of text to the left hand side of their bounding box.
    // CLAY_TEXT_ALIGN_CENTER - Horizontally aligns wrapped lines of text to the center of their bounding box.
    // CLAY_TEXT_ALIGN_RIGHT - Horizontally aligns wrapped lines of text to the right hand side of their bounding box.
    textAlignment : Clay_TextAlignment;
}

Clay_ScrollContainerData :: struct {
    // Note: This is a pointer to the real internal scroll position, mutating it may cause a change in final layout.
    // Intended for use with external functionality that modifies scroll position, such as scroll bars or auto scrolling.
    scrollPosition : *Clay_Vector2;
    // The bounding box of the scroll element.
    scrollContainerDimensions : Clay_Dimensions;
    // The outer dimensions of the inner scroll container content, including the padding of the parent scroll container.
    contentDimensions : Clay_Dimensions;
    // The config that was originally passed to the clip element.
    config : Clay_ClipElementConfig;
    // Indicates whether an actual scroll container matched the provided ID or if the default struct was returned.
    found : bool;
}

Clay__WrappedTextLine :: struct {
    dimensions : Clay_Dimensions;
    line : Clay_String;
}

Clay__Warning :: struct {
    baseMessage : Clay_String;
    dynamicMessage : Clay_String;
}

Clay__TransitionDataInternal :: struct {
    initialState : Clay_TransitionData;
    currentState : Clay_TransitionData;
    targetState : Clay_TransitionData;
    elementThisFrame : *Clay_LayoutElement;
    oldParentRelativePosition : Clay_Vector2;
    elementId : uint32_t;
    parentId : uint32_t;
    siblingIndex : uint32_t;
    elapsedTime : float;
    state : Clay_TransitionState;
    transitionOut : bool;
    reparented : bool;
    activeProperties : Clay_TransitionProperty;
}

Clay__ScrollContainerDataInternal :: struct {
    layoutElement : *Clay_LayoutElement;
    boundingBox : Clay_BoundingBox;
    contentSize : Clay_Dimensions;
    scrollOrigin : Clay_Vector2;
    pointerOrigin : Clay_Vector2;
    scrollMomentum : Clay_Vector2;
    scrollPosition : Clay_Vector2;
    previousDelta : Clay_Vector2;
    momentumTime : float;
    elementId : uint32_t;
    openThisFrame : bool;
    pointerScrollActive : bool;
}

Clay__MeasuredWord :: struct {
    startOffset : int32_t;
    length : int32_t;
    width : float;
    next : int32_t;
}

Clay__MeasureTextCacheItem :: struct {
    unwrappedDimensions : Clay_Dimensions;
    measuredWordsStartIndex : int32_t;
    minWidth : float;
    containsNewlines : bool;
    // Hash map data
    id : uint32_t;
    nextIndex : int32_t;
    generation : uint32_t;
}

Clay__LayoutElementTreeRoot :: struct {
    layoutElementIndex : int32_t;
    parentId : uint32_t; // This can be zero in the case of the root layout tree
    clipElementId : uint32_t; // This can be zero if there is no clip element
    zIndex : int16_t;
    pointerOffset : Clay_Vector2; // Only used when scroll containers are managed externally
}

Clay__LayoutElementTreeNode :: struct {
    layoutElement : *Clay_LayoutElement;
    position : Clay_Vector2;
    nextChildOffset : Clay_Vector2;
    parentMovedThisFramed : bool; // Used to relativise transitions
}

Clay_PointerDataInteractionState :: enum u8 {
    // A left mouse click, or touch occurred this frame.
    CLAY_POINTER_DATA_PRESSED_THIS_FRAME;
    // The left mouse button click or touch happened at some point in the past, and is still currently held down this frame.
    CLAY_POINTER_DATA_PRESSED;
    // The left mouse button click or touch was released this frame.
    CLAY_POINTER_DATA_RELEASED_THIS_FRAME;
    // The left mouse button click or touch is not currently down / was released at some point in the past.
    CLAY_POINTER_DATA_RELEASED;
}

// Information on the current state of pointer interactions this frame.
Clay_PointerData :: struct {
    // The position of the mouse / touch / pointer relative to the root of the layout.
    position : Clay_Vector2;
    // Represents the current state of interaction with clay this frame.
    // CLAY_POINTER_DATA_PRESSED_THIS_FRAME - A left mouse click, or touch occurred this frame.
    // CLAY_POINTER_DATA_PRESSED - The left mouse button click or touch happened at some point in the past, and is still currently held down this frame.
    // CLAY_POINTER_DATA_RELEASED_THIS_FRAME - The left mouse button click or touch was released this frame.
    // CLAY_POINTER_DATA_RELEASED - The left mouse button click or touch is not currently down / was released at some point in the past.
    state : Clay_PointerDataInteractionState;
}


Clay_LayoutElementHashMapItem :: struct { // todo get this struct into a single cache line
    boundingBox : Clay_BoundingBox;
    elementId : Clay_ElementId;
    layoutElement : *Clay_LayoutElement;
    onHoverFunction : (elementId : Clay_ElementId, pointerInfo : Clay_PointerData, userData : *void) -> void #c_call;
    hoverFunctionUserData : *void;
    nextIndex : int32_t;
    generation : uint32_t;
    appearedThisFrame : bool;
    debugData : struct {
        collision : bool;
        collapsed : bool;
    };
}

Clay__TextElementData :: struct {
    text : Clay_String;
    preferredDimensions : Clay_Dimensions;
    wrappedLines : Clay__WrappedTextLineArraySlice;
}

Clay__LayoutElementChildren :: struct {
    elements : *int32_t;
    length : uint16_t;
}

Clay_LayoutElement :: struct {
    children : Clay__LayoutElementChildren;
    dimensions : Clay_Dimensions;
    minDimensions : Clay_Dimensions;
    union {
        config : Clay_ElementDeclaration;
        struct {
            textConfig : Clay_TextElementConfig;
            textElementData : Clay__TextElementData;
        };
    };
    id : uint32_t;
    floatingChildrenCount : uint16_t;
    isTextElement : bool;
    // True if the element is currently in an exit transition, and is "synthetic"
    // i.e. data was retained from previous frames
    exiting : bool;
}

Clay_BooleanWarnings :: struct {
    maxElementsExceeded : bool;
    maxRenderCommandsExceeded : bool;
    maxTextMeasureCacheExceeded : bool;
    textMeasurementFunctionNotSet : bool;
    hashMapCapacityExceeded : bool;
}


Clay_Context :: struct {
    maxElementCount : int32_t;
    maxMeasureTextCacheWordCount : int32_t;
    exitingElementsLength : int32_t;
    exitingElementsChildrenLength : int32_t;
    warningsEnabled : bool;
    rootResizedLastFrame : bool;
    errorHandler : Clay_ErrorHandler;
    booleanWarnings : Clay_BooleanWarnings;
    warnings : Clay__WarningArray;

    pointerInfo : Clay_PointerData;
    layoutDimensions : Clay_Dimensions;
    dynamicElementIndexBaseHash : Clay_ElementId;
    dynamicElementIndex : uint32_t;
    debugModeEnabled : bool;
    disableCulling : bool;
    externalScrollHandlingEnabled : bool;
    debugSelectedElementId : uint32_t;
    generation : uint32_t;
    arenaResetOffset : uintptr_t;
    measureTextUserData : *void;
    queryScrollOffsetUserData : *void;
    internalArena : Clay_Arena;
    // Layout Elements / Render Commands
    layoutElements : Clay_LayoutElementArray;
    renderCommands : Clay_RenderCommandArray;
    openLayoutElementStack : Clay__int32_tArray;
    layoutElementChildren : Clay__int32_tArray;
    layoutElementChildrenBuffer : Clay__int32_tArray;
    reusableElementIndexBuffer : Clay__int32_tArray;
    layoutElementClipElementIds : Clay__int32_tArray;
    // Misc Data Structures
    layoutElementIdStrings : Clay__StringArray;
    wrappedTextLines : Clay__WrappedTextLineArray;
    layoutElementTreeNodeArray1 : Clay__LayoutElementTreeNodeArray;
    layoutElementTreeRoots : Clay__LayoutElementTreeRootArray;
    layoutElementsHashMapInternal : Clay__LayoutElementHashMapItemArray;
    layoutElementsHashMap : Clay__int32_tArray;
    layoutElementsHashMapFreeList : Clay__int32_tArray;
    measureTextHashMapInternal : Clay__MeasureTextCacheItemArray;
    measureTextHashMapInternalFreeList : Clay__int32_tArray;
    measureTextHashMap : Clay__int32_tArray;
    measuredWords : Clay__MeasuredWordArray;
    measuredWordsFreeList : Clay__int32_tArray;
    openClipElementStack : Clay__int32_tArray;
    pointerOverIds : Clay_ElementIdArray;
    scrollContainerDatas : Clay__ScrollContainerDataInternalArray;
    transitionDatas : Clay__TransitionDataInternalArray;
    treeNodeVisited : Clay__boolArray;
    dynamicStringData : Clay__charArray;
}

Clay_ElementData :: struct {
    // The rectangle that encloses this UI element, with the position relative to the root of the layout.
    boundingBox : Clay_BoundingBox;
    // Indicates whether an actual Element matched the provided ID or if the default struct was returned.
    found : bool;
}

Clay__RenderDebugLayoutData :: struct {
    rowCount : int32_t;
    selectedElementRowIndex : int32_t;
}

Clay__DebugElementConfigType :: enum s32 {
    CLAY__ELEMENT_CONFIG_TYPE_BACKGROUND_COLOR;
    CLAY__ELEMENT_CONFIG_TYPE_OVERLAY_COLOR;
    CLAY__ELEMENT_CONFIG_TYPE_CORNER_RADIUS;
    CLAY__ELEMENT_CONFIG_TYPE_TEXT;
    CLAY__ELEMENT_CONFIG_TYPE_ASPECT;
    CLAY__ELEMENT_CONFIG_TYPE_IMAGE;
    CLAY__ELEMENT_CONFIG_TYPE_FLOATING;
    CLAY__ELEMENT_CONFIG_TYPE_CLIP;
    CLAY__ELEMENT_CONFIG_TYPE_BORDER;
    CLAY__ELEMENT_CONFIG_TYPE_CUSTOM;
}

Clay__DebugElementConfigTypeLabelConfig :: struct {
    label : Clay_String;
    color : Clay_Color;
}
