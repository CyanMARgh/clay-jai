#import "Basic";
#import "Math";
#import "Random";

#import "raylib-jai/raylib";

#load "clay_types.jai";
#load "clay_functions.jai";
#load "clay_macros.jai";
#load "clay_and_raylib_handshake.jai";
#load "clay_array.jai";

profilePicture : Texture2D;

FONT_ID_BODY_24 :: 0;
FONT_ID_BODY_16 :: 1;

SortableBox :: struct {
    hide := false;
    id : int;
    color : Clay_Color;
    stringId : string;
}

deinit :: (using box : SortableBox) {
    free(stringId);
}

boxes : [..]SortableBox;

cWHITE :: Clay_Color.{255, 255, 255, 255};

shuffle :: (array : []$T) {
    for < i : 1..array.count-1 {
        j := (cast,trunc(u32)random_get()) % (i + 1);
        swap(*array[i], *array[j]);
    }
}

HandleRandomiseButtonInteraction :: (elementId : Clay_ElementId, pointerData : Clay_PointerData, userData : *void) -> void #c_call {
    jai_context := userData.(*#Context);
    push_context,defer_pop jai_context.*;

    if (pointerData.state == .CLAY_POINTER_DATA_PRESSED_THIS_FRAME) {
        shuffle(boxes);
    }
}

HandleBlueButtonInteraction :: (elementId : Clay_ElementId, pointerData : Clay_PointerData, userData : *void) -> void #c_call {
    jai_context := userData.(*#Context);
    push_context,defer_pop jai_context.*;

    if (pointerData.state == .CLAY_POINTER_DATA_PRESSED_THIS_FRAME) {
        for * boxes {
            index := it.id;
            it.color = .{xx max(255 - index * 4, 0), xx max(255 - index * 2, 0), xx max(255 - index, 0), 255};
        }
    }
}

HandlePinkButtonInteraction :: (elementId : Clay_ElementId, pointerData : Clay_PointerData, userData : *void) -> void #c_call {
    jai_context := userData.(*#Context);
    push_context,defer_pop jai_context.*;

    if (pointerData.state == .CLAY_POINTER_DATA_PRESSED_THIS_FRAME) {
        for * boxes {
            index := it.id;
            it.color = .{xx max(255 - index, 0), xx max(255 - index * 4, 0), xx max(255 - index * 2, 0), 255};
        }
    }
}

HandleNewButtonInteraction :: (elementId : Clay_ElementId, pointerData : Clay_PointerData, userData : *void) -> void #c_call {
    jai_context := userData.(*#Context);
    push_context,defer_pop jai_context.*;

    if (pointerData.state == .CLAY_POINTER_DATA_PRESSED_THIS_FRAME) {
        insert_into := cast,trunc(s64)(cast,trunc(u64)random_get() % xx (boxes.count + 1));
        id := 0;
        for boxes id = max(id, it.id);
        id += 1;

        new_box := SortableBox.{
            id = id,
            color = .{xx max(255 - id, 0), xx max(255 - id * 4, 0), xx max(255 - id * 2, 0), 255},
            stringId = sprint("%", id)
        };

        array_insert_at(*boxes, new_box, insert_into);
    }
}


HandleCellButtonInteraction_userData :: struct {
    jai_context : *#Context;
    n : int;
}
HandleCellButtonInteraction :: (elementId : Clay_ElementId, pointerData : Clay_PointerData, userData : *void) -> void #c_call {
    using cast(*HandleCellButtonInteraction_userData)userData;
    push_context,defer_pop jai_context.*;

    if (pointerData.state == .CLAY_POINTER_DATA_PRESSED_THIS_FRAME) {
        boxes[n].hide = true;
    }
}

EnterExitSlideUp :: (initialState : Clay_TransitionData, properties : Clay_TransitionProperty) -> Clay_TransitionData #c_call {
    targetState := initialState;
    if (properties & .CLAY_TRANSITION_PROPERTY_Y) {
        targetState.boundingBox.y += 20;
    }
    if (properties & .CLAY_TRANSITION_PROPERTY_OVERLAY_COLOR) {
        targetState.overlayColor = Clay_Color.{255, 255, 255, 255};
    }
    return targetState;
}

GG :: () => Clay_Sizing.{CLAY_SIZING_GROW(), CLAY_SIZING_GROW()};

generate_layout :: () -> Clay_RenderCommandArray {
    // frameArena.offset = 0;
    Clay_BeginLayout();
    CLAY(CLAY_ID("OuterContainer"), .{layout = .{layoutDirection = .CLAY_TOP_TO_BOTTOM, sizing = .{width = CLAY_SIZING_GROW(0), height = CLAY_SIZING_GROW(0)}, padding = .{16, 16, 16, 16}, childGap = 12}, backgroundColor = cWHITE}, #code {
        CLAY_AUTO_ID(.{layout.sizing = .{CLAY_SIZING_GROW(), CLAY_SIZING_FIXED(60)}, layout.padding.left = 16, layout.childGap = 16, layout.childAlignment.y = .CLAY_ALIGN_Y_CENTER, cornerRadius = .{12, 12, 12, 12}, backgroundColor = .{174, 143, 204, 255}}, #code {
            CLAY(CLAY_ID("ShuffleButton"), .{
                backgroundColor = ifx Clay_Hovered() then Clay_Color.{154, 123, 184, 255} else Clay_Color.{},
                layout.padding = .{16, 16, 8, 8},
                cornerRadius = CLAY_CORNER_RADIUS(6),
                border = .{color = cWHITE, width = CLAY_BORDER_OUTSIDE(2)},
            }, #code {
                Clay_OnHover(HandleRandomiseButtonInteraction, *context);
                CLAY_TEXT(CLAY_STRING("Randomise"), .{fontSize = 20, textColor = cWHITE});
            });
            CLAY(CLAY_ID("bluebutton"), .{
                backgroundColor = ifx Clay_Hovered() then Clay_Color.{154, 123, 184, 255} else .{},
                layout.padding = .{16, 16, 8, 8},
                cornerRadius = CLAY_CORNER_RADIUS(6),
                border = .{color = cWHITE, width = CLAY_BORDER_OUTSIDE(2)},
            }, #code {
                Clay_OnHover(HandleBlueButtonInteraction, *context);
                CLAY_TEXT(CLAY_STRING("Blue"), .{fontSize = 20, textColor = cWHITE});
            });
            CLAY(CLAY_ID("PinkButton"), .{
                backgroundColor = ifx Clay_Hovered() then Clay_Color.{154, 123, 184, 255} else .{},
                layout.padding = .{16, 16, 8, 8},
                cornerRadius = CLAY_CORNER_RADIUS(6),
                border = .{color = cWHITE, width = CLAY_BORDER_OUTSIDE(2)},
            }, #code {
                Clay_OnHover(HandlePinkButtonInteraction, *context);
                CLAY_TEXT(CLAY_STRING("Pink"), .{fontSize = 20, textColor = cWHITE});
            });
            CLAY(CLAY_ID("AddButton"), .{
                backgroundColor = ifx Clay_Hovered() then   Clay_Color.{154, 123, 184, 255} else .{},
                layout.padding = .{16, 16, 8, 8},
                cornerRadius = CLAY_CORNER_RADIUS(6),
                border = .{color = cWHITE, width = CLAY_BORDER_OUTSIDE(2)},
            }, #code {
                Clay_OnHover(HandleNewButtonInteraction, *context);
                CLAY_TEXT(CLAY_STRING("Add Box"), .{fontSize = 20, textColor = cWHITE});
            });
        });
        index := 0;
        index_visible := 0;
        for i : 0..4 {
            rowId := CLAY_IDI("row", xx i);
            rowData := Clay_GetElementData(rowId);
            CLAY(rowId, .{layout.childGap = 12, layout.sizing = GG()}, #code {
                for j : 0..5 {
                    defer index += 1;
                    defer index_visible += 1;
                    while 1 {
                        if (index >= boxes.count) {
                            break j;
                        }
                        if boxes[index].hide then index += 1; else break;
                    }
                    boxColor := boxes[index].color;
                    darker := Clay_Color.{boxColor.r * 0.9, boxColor.g * 0.9, boxColor.b * 0.9, 255 };
                    CLAY(CLAY_IDI("box", xx boxes[index].id), Clay_ElementDeclaration.{
                        layout.sizing = .{CLAY_SIZING_GROW(), CLAY_SIZING_GROW()},
                        layout.childAlignment = .{.CLAY_ALIGN_X_CENTER, .CLAY_ALIGN_Y_CENTER},
                        backgroundColor = boxColor,
                        overlayColor = ifx Clay_Hovered() then Clay_Color.{ 140, 140, 140, 80 } else Clay_Color.{ 255, 255, 255, 0 },
                        cornerRadius = .{12, 12, 12, 12},
                        border = .{darker, CLAY_BORDER_OUTSIDE(3)},
                        transition = .{
                            handler = Clay_EaseOut,
                            duration = ifx Clay_Hovered() && Clay_GetPointerState().state != .CLAY_POINTER_DATA_PRESSED_THIS_FRAME then 0.0 else 0.5,
                            properties = .CLAY_TRANSITION_PROPERTY_WIDTH | .CLAY_TRANSITION_PROPERTY_POSITION | .CLAY_TRANSITION_PROPERTY_OVERLAY_COLOR | .CLAY_TRANSITION_PROPERTY_BACKGROUND_COLOR,
                            enter = .{setInitialState = EnterExitSlideUp},
                            exit = .{setFinalState = EnterExitSlideUp},
                        }
                    }, #code {
                        userData := New(HandleCellButtonInteraction_userData,, temp);
                        userData.* = .{*context, index};
                        Clay_OnHover(HandleCellButtonInteraction, userData);
                        str := boxes[index].stringId;
                        CLAY_TEXT(.{length = xx str.count, chars = str.data, isStaticallyAllocated = true}, .{
                            fontSize = 32,
                            textColor = ifx boxes[index].id > 29 then Clay_Color.{255, 255, 255, 255} else Clay_Color.{154, 123, 184, 255}
                        });
                    });
                }
            });
        }
    });
    return Clay_EndLayout(GetFrameTime());
}


main :: () {
    totalMemorySize :uint64_t= Clay_MinMemorySize();
    clayMemory := Clay_CreateArenaWithCapacityAndMemory(totalMemorySize, alloc(xx totalMemorySize));
    clay_context := Clay_Initialize(clayMemory, Clay_Dimensions.{cast(float)GetScreenWidth(), cast(float)GetScreenHeight() }, Clay_ErrorHandler.{HandleClayErrors, *context});
    Clay_Raylib_Initialize(1024, 768, "Clay - Raylib Renderer Example", .FLAG_VSYNC_HINT | .FLAG_WINDOW_RESIZABLE | .FLAG_MSAA_4X_HINT);

    fonts : [2]Font;
    fonts[FONT_ID_BODY_24] = LoadFontEx("resources/Roboto-Regular.ttf", 48, null, 400);
    SetTextureFilter(fonts[FONT_ID_BODY_24].texture, .TEXTURE_FILTER_BILINEAR);
    fonts[FONT_ID_BODY_16] = LoadFontEx("resources/Roboto-Regular.ttf", 32, null, 400);
    SetTextureFilter(fonts[FONT_ID_BODY_16].texture, .TEXTURE_FILTER_BILINEAR);
    {
        user_data := Raylib_MeasureText_User_Data.{jai_context=*context, fonts=fonts};
        Clay_SetMeasureTextFunction(Raylib_MeasureText, *user_data);
    }

    profilePicture = LoadTexture("resources/profile-picture.png");

    INITIAL_BOXES_COUNT :: 30;

    for i : 0..INITIAL_BOXES_COUNT-1 {
        array_add(*boxes, .{
            id = i,
            color = .{xx max(255 - i, 0), xx max(255 - i * 4, 0), xx max(255 - i * 2, 0), 255},
            stringId = sprint("%", i),
        });
    }

    while !WindowShouldClose() {
        Clay_raylib_frame(fonts, generate_layout);
        reset_temporary_storage();
    }
    Clay_Raylib_Close();
}
