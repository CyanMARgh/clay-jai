overlayShader : Shader;
colorLoc : s32;
overlayEnabled := false;

debugEnabled : bool;
scrollbarData : struct {
    clickOrigin : Clay_Vector2;
    positionOrigin : Clay_Vector2;
    mouseDown :bool;
}



HandleClayErrors :: (using errorData : Clay_ErrorData) #c_call {
    jai_context := cast(*#Context)userData;
    push_context,defer_pop jai_context.*;
    print("%: %\n", errorType, to_jai_string(errorText));
    exit(1);
}

InitOverlay :: () {
    overlayShader = LoadShaderFromMemory(null, overlayShaderCode);
    colorLoc = GetShaderLocation(overlayShader, "overlayColor");
}

overlayShaderCode :: #string GLSL
#version 330

in vec2 fragTexCoord;
in vec4 fragColor;

uniform sampler2D texture0;
uniform vec4 overlayColor;

out vec4 finalColor;

void main() {
    vec4 texelColor = texture(texture0, fragTexCoord) * fragColor;
    vec3 blendedRGB = mix(texelColor.rgb, overlayColor.rgb, overlayColor.a);
    finalColor = vec4(blendedRGB, texelColor.a);
}
GLSL;

Clay_Raylib_Initialize :: (width : s32, height : s32, title : *char, flags : ConfigFlags) {
    SetConfigFlags(flags);
    InitWindow(width, height, title);
    InitOverlay();
//    EnableEventWaiting();
}

Clay_Raylib_Close :: () {
    // if(temp_render_buffer) free(temp_render_buffer);
    // temp_render_buffer_len = 0;

    CloseWindow();
}



Raylib_MeasureText_User_Data :: struct {
    jai_context : *#Context;
    fonts : [2]Font;
}
Raylib_MeasureText :: (text : Clay_StringSlice, config : *Clay_TextElementConfig, userData : *void) -> Clay_Dimensions #c_call {
    using cast(*Raylib_MeasureText_User_Data)userData;
    push_context jai_context.* {
        // print("(0)\n");
        // Measure string size for Font
        textSize := Clay_Dimensions.{};

        maxTextWidth :float= 0.0;
        lineTextWidth :float= 0;
        maxLineCharCount :s32= 0;
        lineCharCount :s32= 0;

        textHeight :float= xx config.fontSize;
        fontToUse := fonts[config.fontId];
        // Font failed to load, likely the fonts are in the wrong place relative to the execution dir.
        // RayLib ships with a default font, so we can continue with that built in one. 
        if (!fontToUse.glyphs) {
            fontToUse = GetFontDefault();
        }

        scaleFactor :float= config.fontSize/cast(float)fontToUse.baseSize;

        for i : 0..text.length-1 {
            defer lineCharCount += 1;
            if (text.chars[i] == #char"\n") {
                maxTextWidth = max(maxTextWidth, lineTextWidth);
                maxLineCharCount = max(maxLineCharCount, lineCharCount);
                lineTextWidth = 0;
                lineCharCount = 0;
                continue;
            }
            index :s32= text.chars[i] - 32;
            if fontToUse.glyphs[index].advanceX != 0 {
                lineTextWidth += fontToUse.glyphs[index].advanceX;
            } else {
                lineTextWidth += (fontToUse.recs[index].width + fontToUse.glyphs[index].offsetX);
            }
        }

        maxTextWidth = max(maxTextWidth, lineTextWidth);
        maxLineCharCount = max(maxLineCharCount, lineCharCount);

        textSize.width = maxTextWidth * scaleFactor + (lineCharCount * config.letterSpacing);
        textSize.height = textHeight;
        // print("(1)\n"); 
        return textSize;
    }
}

roundf :: (x:float)->float #foreign libm;

CLAY_COLOR_TO_RAYLIB_COLOR :: (color) => Color.{r = cast(u8)roundf(color.r), g = cast(u8)roundf(color.g), b = cast(u8)roundf(color.b), a = cast(u8)roundf(color.a)};

SetColorOverlay :: (color : Color) {
    overlayEnabled = true;
    colorFloat := float.[
        cast(float)color.r/255.0,
        cast(float)color.g/255.0,
        cast(float)color.b/255.0,
        cast(float)color.a/255.0,
    ];

    SetShaderValue(overlayShader, colorLoc, colorFloat.data, .SHADER_UNIFORM_VEC4);
    BeginShaderMode(overlayShader);
}

DisableColorOverlay :: () {
    if (overlayEnabled) {
        EndShaderMode();
        overlayEnabled = false;
    }
}

Clay_Raylib_Render :: (_renderCommands : Clay_RenderCommandArray, fonts : []Font) {
    renderCommands := to_jai_array(_renderCommands);
    for renderCommands {
        renderCommand := it;
        boundingBox := Clay_BoundingBox.{renderCommand.boundingBox.x, renderCommand.boundingBox.y, renderCommand.boundingBox.width, renderCommand.boundingBox.height};

        if renderCommand.commandType == {
        case .CLAY_RENDER_COMMAND_TYPE_TEXT;
            // print("> %\n", renderCommand.renderData.text);

            textData := *renderCommand.renderData.text;
            font := fonts[textData.fontId];

            strlen :s32= textData.stringContents.length + 1;

            // if (strlen > temp_render_buffer_len) {
            //     // Grow the temp buffer if we need a larger string
            //     if(temp_render_buffer) free(temp_render_buffer);
            //     temp_render_buffer = (char *) malloc(strlen);
            //     temp_render_buffer_len = strlen;
            // }

            // Raylib uses standard C strings so isn't compatible with cheap slices, we need to clone the string to append null terminator
            // memcpy(temp_render_buffer, textData->stringContents.chars, textData->stringContents.length);
            // temp_render_buffer[textData->stringContents.length] = '\0';
            str := temp_c_string(to_jai_string(textData.stringContents));

            DrawTextEx(font, str, .{boundingBox.x, boundingBox.y}, cast(float)textData.fontSize, cast(float)textData.letterSpacing, CLAY_COLOR_TO_RAYLIB_COLOR(textData.textColor));
        case .CLAY_RENDER_COMMAND_TYPE_IMAGE;
            imageTexture := renderCommand.renderData.image.imageData.(*Texture2D).*;
            tintColor := renderCommand.renderData.image.backgroundColor;
            if (tintColor.r == 0 && tintColor.g == 0 && tintColor.b == 0 && tintColor.a == 0) {
                tintColor = Clay_Color.{255, 255, 255, 255};
            }
            DrawTexturePro(
                imageTexture,
                Rectangle.{0, 0, cast(float)imageTexture.width, cast(float)imageTexture.height },
                Rectangle.{boundingBox.x, boundingBox.y, boundingBox.width, boundingBox.height},
                Vector2.{},
                0,
                CLAY_COLOR_TO_RAYLIB_COLOR(tintColor)
            );
        case .CLAY_RENDER_COMMAND_TYPE_SCISSOR_START;
            BeginScissorMode(cast(s32)roundf(boundingBox.x), cast(s32)roundf(boundingBox.y), cast(s32)roundf(boundingBox.width), cast(s32)roundf(boundingBox.height));
        case .CLAY_RENDER_COMMAND_TYPE_SCISSOR_END;
            EndScissorMode();
        case .CLAY_RENDER_COMMAND_TYPE_OVERLAY_COLOR_START;
            SetColorOverlay(CLAY_COLOR_TO_RAYLIB_COLOR(renderCommand.renderData.overlayColor.color));
        case .CLAY_RENDER_COMMAND_TYPE_OVERLAY_COLOR_END;
            DisableColorOverlay();
        case .CLAY_RENDER_COMMAND_TYPE_RECTANGLE;
            config := renderCommand.renderData.rectangle;
            if (config.cornerRadius.topLeft > 0) {
                radius :float= (config.cornerRadius.topLeft * 2) / cast(float)(ifx (boundingBox.width > boundingBox.height) then boundingBox.height else boundingBox.width);
                DrawRectangleRounded(Rectangle.{ boundingBox.x, boundingBox.y, boundingBox.width, boundingBox.height}, radius, 8, CLAY_COLOR_TO_RAYLIB_COLOR(config.backgroundColor));
            } else {
                DrawRectangle(cast(s32)boundingBox.x, cast(s32)boundingBox.y, cast(s32)boundingBox.width, cast(s32)boundingBox.height, CLAY_COLOR_TO_RAYLIB_COLOR(config.backgroundColor));
            }
        case .CLAY_RENDER_COMMAND_TYPE_BORDER;
            config := renderCommand.renderData.border;
            // Left border
            if (config.width.left > 0) {
                DrawRectangleV(.{cast(float)(boundingBox.x), cast(float)(boundingBox.y + config.cornerRadius.topLeft)}, .{cast(float)(config.width.left), cast(float)(boundingBox.height - config.cornerRadius.topLeft - config.cornerRadius.bottomLeft)}, CLAY_COLOR_TO_RAYLIB_COLOR(config.color));
            }
            // Right border
            if (config.width.right > 0) {
                DrawRectangleV(.{cast(float)(boundingBox.x + boundingBox.width - config.width.right), cast(float)(boundingBox.y + config.cornerRadius.topRight)}, .{cast(float)(config.width.right), cast(float)(boundingBox.height - config.cornerRadius.topRight - config.cornerRadius.bottomRight)}, CLAY_COLOR_TO_RAYLIB_COLOR(config.color));
            }
            // Top border
            if (config.width.top > 0) {
                DrawRectangleV(.{cast(float)(boundingBox.x + config.cornerRadius.topLeft), cast(float)(boundingBox.y)}, .{cast(float)(boundingBox.width - config.cornerRadius.topLeft - config.cornerRadius.topRight), cast(float)config.width.top}, CLAY_COLOR_TO_RAYLIB_COLOR(config.color));
            }
            // Bottom border
            if (config.width.bottom > 0) {
                DrawRectangleV(.{cast(float)(boundingBox.x + config.cornerRadius.bottomLeft), cast(float)(boundingBox.y + boundingBox.height - config.width.bottom)}, .{cast(float)(boundingBox.width - config.cornerRadius.bottomLeft - config.cornerRadius.bottomRight), cast(float)config.width.bottom}, CLAY_COLOR_TO_RAYLIB_COLOR(config.color));
            }
            if (config.cornerRadius.topLeft > 0) {
                DrawRing(.{roundf(boundingBox.x + config.cornerRadius.topLeft), roundf(boundingBox.y + config.cornerRadius.topLeft) }, roundf(config.cornerRadius.topLeft - config.width.top), config.cornerRadius.topLeft, 180, 270, 10, CLAY_COLOR_TO_RAYLIB_COLOR(config.color));
            }
            if (config.cornerRadius.topRight > 0) {
                DrawRing(Vector2.{ roundf(boundingBox.x + boundingBox.width - config.cornerRadius.topRight), roundf(boundingBox.y + config.cornerRadius.topRight) }, roundf(config.cornerRadius.topRight - config.width.top), config.cornerRadius.topRight, 270, 360, 10, CLAY_COLOR_TO_RAYLIB_COLOR(config.color));
            }
            if (config.cornerRadius.bottomLeft > 0) {
                DrawRing(Vector2.{ roundf(boundingBox.x + config.cornerRadius.bottomLeft), roundf(boundingBox.y + boundingBox.height - config.cornerRadius.bottomLeft) }, roundf(config.cornerRadius.bottomLeft - config.width.bottom), config.cornerRadius.bottomLeft, 90, 180, 10, CLAY_COLOR_TO_RAYLIB_COLOR(config.color));
            }
            if (config.cornerRadius.bottomRight > 0) {
                DrawRing(Vector2.{ roundf(boundingBox.x + boundingBox.width - config.cornerRadius.bottomRight), roundf(boundingBox.y + boundingBox.height - config.cornerRadius.bottomRight) }, roundf(config.cornerRadius.bottomRight - config.width.bottom), config.cornerRadius.bottomRight, 0.1, 90, 10, CLAY_COLOR_TO_RAYLIB_COLOR(config.color));
            }
    //     case CLAY_RENDER_COMMAND_TYPE_CUSTOM: {
    //         Clay_CustomRenderData *config = &renderCommand->renderData.custom;
    //         CustomLayoutElement *customElement = (CustomLayoutElement *)config->customData;
    //         if (!customElement) continue;
    //         switch (customElement->type) {
    //             case CUSTOM_LAYOUT_ELEMENT_TYPE_3D_MODEL: {
    //                 Clay_BoundingBox rootBox = renderCommands.internalArray[0].boundingBox;
    //                 float scaleValue = CLAY__MIN(CLAY__MIN(1, 768 / rootBox.height) * CLAY__MAX(1, rootBox.width / 1024), 1.5f);
    //                 Ray positionRay = GetScreenToWorldPointWithZDistance(Vector2.{ renderCommand->boundingBox.x + renderCommand->boundingBox.width / 2, renderCommand->boundingBox.y + (renderCommand->boundingBox.height / 2) + 20 }, Raylib_camera, (int)roundf(rootBox.width), (int)roundf(rootBox.height), 140);
    //                 BeginMode3D(Raylib_camera);
    //                     DrawModel(customElement->customData.model.model, positionRay.position, customElement->customData.model.scale * scaleValue, WHITE);        // Draw 3d model with texture
    //                 EndMode3D();
    //                 break;
    //             }
    //             default: break;
    //         }
    //         break;
    //     }
        case;
            assert(false, "not implemented: %!\n", renderCommand.commandType);
        }
    }
}

Clay_raylib_frame :: (fonts : []Font, generate_layout : () -> Clay_RenderCommandArray) {
    mouseWheelDelta := GetMouseWheelMoveV();

    if (IsKeyPressed(.KEY_D)) {
        debugEnabled = !debugEnabled;
        Clay_SetDebugModeEnabled(debugEnabled);
    }

    mousePosition := GetMousePosition();
    Clay_SetPointerState(mousePosition, IsMouseButtonDown(0) && !scrollbarData.mouseDown);
    Clay_SetLayoutDimensions(Clay_Dimensions.{cast(float)GetScreenWidth(), cast(float)GetScreenHeight()});
    if (!IsMouseButtonDown(0)) {
        scrollbarData.mouseDown = false;
    }

    if (IsMouseButtonDown(0) && !scrollbarData.mouseDown && Clay_PointerOver(Clay__HashString(CLAY_STRING("ScrollBar"), 0))) {
        scrollContainerData := Clay_GetScrollContainerData(Clay__HashString(CLAY_STRING("MainContent"), 0));
        scrollbarData.clickOrigin = mousePosition;
        scrollbarData.positionOrigin = scrollContainerData.scrollPosition.*;
        scrollbarData.mouseDown = true;
    } else if (scrollbarData.mouseDown) {
        scrollContainerData := Clay_GetScrollContainerData(Clay__HashString(CLAY_STRING("MainContent"), 0));
        if (scrollContainerData.contentDimensions.height > 0) {
            ratio := Clay_Vector2.{
                scrollContainerData.contentDimensions.width / scrollContainerData.scrollContainerDimensions.width,
                scrollContainerData.contentDimensions.height / scrollContainerData.scrollContainerDimensions.height,
            };
            if (scrollContainerData.config.vertical) {
                scrollContainerData.scrollPosition.y = scrollbarData.positionOrigin.y + (scrollbarData.clickOrigin.y - mousePosition.y) * ratio.y;
            }
            if (scrollContainerData.config.horizontal) {
                scrollContainerData.scrollPosition.x = scrollbarData.positionOrigin.x + (scrollbarData.clickOrigin.x - mousePosition.x) * ratio.x;
            }
        }
    }

    Clay_UpdateScrollContainers(true, mouseWheelDelta * 2, GetFrameTime());
    renderCommands := generate_layout();

    BeginDrawing();
    ClearBackground(BLACK);
    Clay_Raylib_Render(renderCommands, fonts);
    EndDrawing();
}