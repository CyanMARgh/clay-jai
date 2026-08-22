// "button that does nothing"
CLAY_TEXT_CONFIG :: (x : Clay_TextElementConfig) -> Clay_TextElementConfig { return x; }

// Clay_EaseOut ::(arguments : Clay_TransitionCallbackArguments) -> bool #foreign libclay;
Clay_EaseOut :: (arguments : Clay_TransitionCallbackArguments) -> bool #c_call {
    dummy_context: #Context;
    push_context,defer_pop dummy_context;

    ratio :float= 1;
    if (arguments.duration > 0) {
        ratio = CLAY__MIN(arguments.elapsedTime / arguments.duration, 1);
    }
    inverse := 1.0 - ratio;
    lerpAmount := 1.0 - (inverse * inverse * inverse);
    if (arguments.properties & .CLAY_TRANSITION_PROPERTY_X) {
        arguments.current.boundingBox.x = CLAY__LERP(arguments.initial.boundingBox.x, arguments.target.boundingBox.x, lerpAmount);
    }
    if (arguments.properties & .CLAY_TRANSITION_PROPERTY_Y) {
        arguments.current.boundingBox.y = CLAY__LERP(arguments.initial.boundingBox.y, arguments.target.boundingBox.y, lerpAmount);
    }
    if (arguments.properties & .CLAY_TRANSITION_PROPERTY_WIDTH) {
        arguments.current.boundingBox.width = CLAY__LERP(arguments.initial.boundingBox.width, arguments.target.boundingBox.width, lerpAmount);
    }
    if (arguments.properties & .CLAY_TRANSITION_PROPERTY_HEIGHT) {
        arguments.current.boundingBox.height = CLAY__LERP(arguments.initial.boundingBox.height, arguments.target.boundingBox.height, lerpAmount);
    }
    if (arguments.properties & .CLAY_TRANSITION_PROPERTY_BACKGROUND_COLOR) {
        arguments.current.backgroundColor = Clay_Color.{
            r = CLAY__LERP(arguments.initial.backgroundColor.r, arguments.target.backgroundColor.r, lerpAmount),
            g = CLAY__LERP(arguments.initial.backgroundColor.g, arguments.target.backgroundColor.g, lerpAmount),
            b = CLAY__LERP(arguments.initial.backgroundColor.b, arguments.target.backgroundColor.b, lerpAmount),
            a = CLAY__LERP(arguments.initial.backgroundColor.a, arguments.target.backgroundColor.a, lerpAmount),
        };
    }
    if (arguments.properties & .CLAY_TRANSITION_PROPERTY_OVERLAY_COLOR) {
        arguments.current.overlayColor = Clay_Color.{
            r = CLAY__LERP(arguments.initial.overlayColor.r, arguments.target.overlayColor.r, lerpAmount),
            g = CLAY__LERP(arguments.initial.overlayColor.g, arguments.target.overlayColor.g, lerpAmount),
            b = CLAY__LERP(arguments.initial.overlayColor.b, arguments.target.overlayColor.b, lerpAmount),
            a = CLAY__LERP(arguments.initial.overlayColor.a, arguments.target.overlayColor.a, lerpAmount),
        };
    }
    if (arguments.properties & .CLAY_TRANSITION_PROPERTY_BORDER_COLOR) {
        arguments.current.borderColor = Clay_Color.{
            r = CLAY__LERP(arguments.initial.borderColor.r, arguments.target.borderColor.r, lerpAmount),
            g = CLAY__LERP(arguments.initial.borderColor.g, arguments.target.borderColor.g, lerpAmount),
            b = CLAY__LERP(arguments.initial.borderColor.b, arguments.target.borderColor.b, lerpAmount),
            a = CLAY__LERP(arguments.initial.borderColor.a, arguments.target.borderColor.a, lerpAmount),
        };
    }
    if (arguments.properties & .CLAY_TRANSITION_PROPERTY_BORDER_WIDTH) {
        arguments.current.borderWidth = Clay_BorderWidth.{
            left = cast(uint16_t)CLAY__LERP(arguments.initial.borderWidth.left, arguments.target.borderWidth.left, lerpAmount),
            right = cast(uint16_t)CLAY__LERP(arguments.initial.borderWidth.right, arguments.target.borderWidth.right, lerpAmount),
            top = cast(uint16_t)CLAY__LERP(arguments.initial.borderWidth.top, arguments.target.borderWidth.top, lerpAmount),
            bottom = cast(uint16_t)CLAY__LERP(arguments.initial.borderWidth.bottom, arguments.target.borderWidth.bottom, lerpAmount),
            betweenChildren = cast(uint16_t)CLAY__LERP(arguments.initial.borderWidth.betweenChildren, arguments.target.borderWidth.betweenChildren, lerpAmount),
        };
    }
    return ratio >= 1;
}

// Clay_GetElementData :: (id : Clay_ElementId) -> Clay_ElementData #foreign libclay;
Clay_GetElementData :: (id : Clay_ElementId) -> Clay_ElementData {
    item := Clay__GetHashMapItem(id.id);
    if(item ==  DEFAULT_PTR(Clay_LayoutElementHashMapItem)) {
        return .{};
    }

    return .{
        boundingBox = item.boundingBox,
        found = true
    };
}

// Clay__GetHashMapItem :: (id : uint32_t) -> *Clay_LayoutElementHashMapItem #foreign libclay;
Clay__GetHashMapItem :: (id : uint32_t) -> *Clay_LayoutElementHashMapItem {
    clay_context := Clay_GetCurrentContext();
    hashBucket :uint32_t= (id % cast(uint32_t)clay_context.layoutElementsHashMap.capacity);
    elementIndex :int32_t= clay_context.layoutElementsHashMap.internalArray[hashBucket];
    while (elementIndex != -1) {
        hashEntry := Array_Get(*clay_context.layoutElementsHashMapInternal, elementIndex);
        if (hashEntry.elementId.id == id) {
            return hashEntry;
        }
        elementIndex = hashEntry.nextIndex;
    }

    return DEFAULT_PTR(Clay_LayoutElementHashMapItem);
}

Clay_GetElementIdWithIndex :: (idString : Clay_String, index : uint32_t) -> Clay_ElementId {
    return Clay__HashStringWithOffset(idString, index, 0);
}

// Clay__HashStringWithOffset :: (key : Clay_String, offset : uint32_t, seed : uint32_t) -> Clay_ElementId #foreign libclay;
Clay__HashStringWithOffset :: (key : Clay_String, offset : uint32_t, seed : uint32_t) -> Clay_ElementId {
    hash :uint32_t= 0;
    base :uint32_t= seed;

    for i : 0..key.length-1 {
        base += key.chars[i];
        base += (base << 10);
        base ^= (base >> 6);
    }
    hash = base;
    hash += offset;
    hash += (hash << 10);
    hash ^= (hash >> 6);

    hash += (hash << 3);
    base += (base << 3);
    hash ^= (hash >> 11);
    base ^= (base >> 11);
    hash += (hash << 15);
    base += (base << 15);
    return .{id = hash + 1, offset = offset, baseId = base + 1, stringId = key}; // Reserve the hash result of zero as "null id"
}

// Clay_OnHover :: (onHoverFunction : (elementId : Clay_ElementId, pointerData : Clay_PointerData, userData : *void) -> void #c_call, userData : *void) -> void #foreign libclay;
Clay_OnHover :: (onHoverFunction : (elementId : Clay_ElementId, pointerInfo : Clay_PointerData, userData : *void)->void #c_call, userData : *void) {
    clay_context := Clay_GetCurrentContext();
    if (clay_context.booleanWarnings.maxElementsExceeded) {
        return;
    }
    openLayoutElement := Clay__GetOpenLayoutElement();
    hashMapItem := Clay__GetHashMapItem(openLayoutElement.id);
    hashMapItem.onHoverFunction = onHoverFunction;
    hashMapItem.hoverFunctionUserData = userData;
}

// Clay_BeginLayout :: () #foreign libclay;
Clay_BeginLayout :: () {
    clay_context := Clay_GetCurrentContext();
    Clay__InitializeEphemeralMemory(clay_context);
    clay_context.generation += 1;
    clay_context.dynamicElementIndex = 0;
    // Set up the root container that covers the entire window
    rootDimensions := Clay_Dimensions.{clay_context.layoutDimensions.width, clay_context.layoutDimensions.height};
    if (clay_context.debugModeEnabled) {
        rootDimensions.width -= cast(float)Clay__GetdebugViewWidth();
    }
    clay_context.booleanWarnings = .{};
    Clay__OpenElementWithId(CLAY_ID("Clay__RootContainer"));
    Clay__ConfigureOpenElement(.{
        layout = .{sizing = .{CLAY_SIZING_FIXED((rootDimensions.width)), CLAY_SIZING_FIXED(rootDimensions.height)}}
    });
    array_add(*clay_context.openLayoutElementStack, 0);
    array_add(*clay_context.layoutElementTreeRoots, Clay__LayoutElementTreeRoot.{layoutElementIndex = 0});
}

// Clay__InitializeEphemeralMemory :: (clay_context : *Clay_Context) -> void #foreign libclay;
Clay__InitializeEphemeralMemory :: (clay_context : *Clay_Context) {
    maxElementCount :s32= clay_context.maxElementCount;
    // Ephemeral Memory - reset every frame
    arena := *clay_context.internalArena;
    arena.nextAllocation = clay_context.arenaResetOffset;

    clay_context.layoutElementChildrenBuffer = Allocate_Arena(maxElementCount, int32_t, arena);
    clay_context.layoutElements = Allocate_Arena(maxElementCount, Clay_LayoutElement, arena);
    // clay_context.warnings = Allocate_Arena(100, Clay__Warning, arena);
    clay_context.warnings = Clay__WarningArray_Allocate_Arena(100, arena);

    clay_context.layoutElementIdStrings = Allocate_Arena(maxElementCount, Clay_String, arena);
    clay_context.wrappedTextLines = Allocate_Arena(maxElementCount, Clay__WrappedTextLine, arena);
    clay_context.layoutElementTreeNodeArray1 = Allocate_Arena(maxElementCount, Clay__LayoutElementTreeNode, arena);
    clay_context.layoutElementTreeRoots = Allocate_Arena(maxElementCount, Clay__LayoutElementTreeRoot, arena);
    clay_context.layoutElementChildren = Allocate_Arena(maxElementCount, int32_t, arena);
    clay_context.openLayoutElementStack = Allocate_Arena(maxElementCount, int32_t, arena);
    clay_context.renderCommands = Allocate_Arena(maxElementCount, Clay_RenderCommand, arena);
    clay_context.treeNodeVisited = Allocate_Arena(maxElementCount, bool, arena);
    clay_context.treeNodeVisited.length = clay_context.treeNodeVisited.capacity; // This array is accessed directly rather than behaving as a list
    clay_context.openClipElementStack = Allocate_Arena(maxElementCount, int32_t, arena);
    clay_context.reusableElementIndexBuffer = Allocate_Arena(maxElementCount, int32_t, arena);
    clay_context.layoutElementClipElementIds = Allocate_Arena(maxElementCount, int32_t, arena);
    clay_context.dynamicStringData = Allocate_Arena(maxElementCount, char, arena);
}

// Clay__InitializePersistentMemory :: (clay_context : *Clay_Context) -> void #foreign libclay;
Clay__InitializePersistentMemory :: (clay_context : *Clay_Context) {
    // Persistent memory - initialized once and not reset
    maxElementCount :int32_t= clay_context.maxElementCount;
    maxMeasureTextCacheWordCount :int32_t= clay_context.maxMeasureTextCacheWordCount;
    arena := *clay_context.internalArena;

    clay_context.scrollContainerDatas = Allocate_Arena(100, Clay__ScrollContainerDataInternal, arena);
    clay_context.transitionDatas = Allocate_Arena(200, Clay__TransitionDataInternal, arena);
    clay_context.layoutElementsHashMapInternal = Allocate_Arena(maxElementCount, Clay_LayoutElementHashMapItem, arena);
    clay_context.layoutElementsHashMap = Allocate_Arena(maxElementCount, int32_t, arena);
    clay_context.layoutElementsHashMapFreeList = Allocate_Arena(maxElementCount, int32_t, arena);
    clay_context.measureTextHashMapInternal = Allocate_Arena(maxElementCount, Clay__MeasureTextCacheItem, arena);
    clay_context.measureTextHashMapInternalFreeList = Allocate_Arena(maxElementCount, int32_t, arena);
    clay_context.measuredWordsFreeList = Allocate_Arena(maxMeasureTextCacheWordCount, int32_t, arena);
    clay_context.measureTextHashMap = Allocate_Arena(maxElementCount, int32_t, arena);
    clay_context.measuredWords = Allocate_Arena(maxMeasureTextCacheWordCount, Clay__MeasuredWord, arena);
    clay_context.pointerOverIds = Allocate_Arena(maxElementCount, Clay_ElementId, arena);
    clay_context.arenaResetOffset = arena.nextAllocation;
}

// Clay_MinMemorySize :: () -> uint32_t #foreign libclay;
Clay_MinMemorySize :: () -> uint32_t {
    fakeContext := Clay_Context.{
        maxElementCount = Clay__GetdefaultMaxElementCount(),
        maxMeasureTextCacheWordCount = Clay__GetdefaultMaxMeasureTextWordCacheCount(),
        internalArena = .{
            capacity = SIZE_MAX,
            memory = NULL,
        }
    };
    currentContext := Clay_GetCurrentContext();
    if (currentContext) {
        fakeContext.maxElementCount = currentContext.maxElementCount;
        fakeContext.maxMeasureTextCacheWordCount = currentContext.maxMeasureTextCacheWordCount;
    }
    // Reserve space in the arena for the context, important for calculating min memory size correctly
    Clay__Context_Allocate_Arena(*fakeContext.internalArena);
    Clay__InitializePersistentMemory(*fakeContext);
    Clay__InitializeEphemeralMemory(*fakeContext);
    return cast(uint32_t)fakeContext.internalArena.nextAllocation + 128;
}

// Clay_CreateArenaWithCapacityAndMemory :: (capacity : size_t, memory : *void) -> Clay_Arena #foreign libclay;
Clay_CreateArenaWithCapacityAndMemory :: (capacity : size_t, memory : *void) -> Clay_Arena {
    return .{
        capacity = capacity,
        memory = cast(*char)memory
    };
}

// Clay_Initialize :: (arena : Clay_Arena, layoutDimensions : Clay_Dimensions, errorHandler : Clay_ErrorHandler) -> *Clay_Context #foreign libclay;
Clay_Initialize :: (_arena : Clay_Arena, layoutDimensions : Clay_Dimensions, errorHandler : Clay_ErrorHandler) -> *Clay_Context {
    arena := _arena;
    // Cacheline align memory passed in
    baseOffset :uintptr_t= 64 - (cast(uintptr_t)arena.memory % 64);
    baseOffset = ifx baseOffset == 64 then 0 else baseOffset;
    arena.memory += baseOffset;
    clay_context := Clay__Context_Allocate_Arena(*arena);
    if (clay_context == NULL) return NULL;
    // DEFAULTS
    oldContext := Clay_GetCurrentContext();
    clay_context.* = Clay_Context.{
        maxElementCount = ifx oldContext then oldContext.maxElementCount else Clay__GetdefaultMaxElementCount(),
        maxMeasureTextCacheWordCount = ifx oldContext then oldContext.maxMeasureTextCacheWordCount else Clay__GetdefaultMaxMeasureTextWordCacheCount(),
        errorHandler = ifx errorHandler.errorHandlerFunction then errorHandler else Clay_ErrorHandler.{Clay__ErrorHandlerFunctionDefault, null},
        layoutDimensions = layoutDimensions,
        internalArena = arena,
    };
    Clay_SetCurrentContext(clay_context);
    Clay__InitializePersistentMemory(clay_context);
    Clay__InitializeEphemeralMemory(clay_context);
    for i : 0..clay_context.layoutElementsHashMap.capacity-1 {
        clay_context.layoutElementsHashMap.internalArray[i] = -1;
    }
    for i : 0..clay_context.measureTextHashMap.capacity-1 {
        clay_context.measureTextHashMap.internalArray[i] = 0;
    }
    clay_context.measureTextHashMapInternal.length = 1; // Reserve the 0 value to mean "no next element"
    clay_context.layoutDimensions = layoutDimensions;
    return clay_context;
}

// Clay__OpenElement :: () -> void #foreign libclay;
Clay__OpenElement :: () {
    clay_context := Clay_GetCurrentContext();
    if (clay_context.layoutElements.length == clay_context.layoutElements.capacity - 1 || clay_context.booleanWarnings.maxElementsExceeded) {
        clay_context.booleanWarnings.maxElementsExceeded = true;
        return;
    }
    layoutElement : Clay_LayoutElement;
    openLayoutElement := Array_Add(*clay_context.layoutElements, layoutElement);
    Array_Add(*clay_context.openLayoutElementStack, clay_context.layoutElements.length - 1);
    // Generate an ID
    parentElement := Array_Get(*clay_context.layoutElements, Array_GetValue(*clay_context.openLayoutElementStack, clay_context.openLayoutElementStack.length - 2));
    offset :uint32_t= parentElement.children.length + parentElement.floatingChildrenCount;
    elementId := Clay__HashNumber(offset, parentElement.id);
    openLayoutElement.id = elementId.id;
    Clay__AddHashMapItem(elementId, openLayoutElement);
    Array_Add(*clay_context.layoutElementIdStrings, elementId.stringId);
    if (clay_context.openClipElementStack.length > 0) {
        Array_Set(*clay_context.layoutElementClipElementIds, clay_context.layoutElements.length - 1, Array_GetValue(*clay_context.openClipElementStack, cast(s32)clay_context.openClipElementStack.length - 1));
    } else {
        Array_Set(*clay_context.layoutElementClipElementIds, clay_context.layoutElements.length - 1, 0);
    }
}


Clay__ErrorHandlerFunctionDefault :: (errorText : Clay_ErrorData) #c_call {
    // do nothing
}

// Clay__AddHashMapItem :: (elementId : Clay_ElementId, layoutElement : *Clay_LayoutElement) -> *Clay_LayoutElementHashMapItem #foreign libclay;
Clay__AddHashMapItem :: (elementId : Clay_ElementId, layoutElement : *Clay_LayoutElement) -> *Clay_LayoutElementHashMapItem {
    clay_context := Clay_GetCurrentContext();
    if (clay_context.layoutElementsHashMapInternal.length == clay_context.layoutElementsHashMapInternal.capacity - 1) {
        if (!clay_context.booleanWarnings.hashMapCapacityExceeded) {
            clay_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
                errorType = .CLAY_ERROR_TYPE_HASH_MAP_CAPACITY_EXCEEDED,
                errorText = CLAY_STRING("Clay has run out of space in it's internal element ID hashmap.  Try using Clay_SetMaxElementCount() with a higher value."),
                userData = clay_context.errorHandler.userData
            });
            clay_context.booleanWarnings.hashMapCapacityExceeded = true;
        }
        return NULL;
    }
    item := Clay_LayoutElementHashMapItem.{elementId = elementId, layoutElement = layoutElement, nextIndex = -1, generation = clay_context.generation + 1, appearedThisFrame = true};
    hashBucket :uint32_t= elementId.id % cast(uint32_t)clay_context.layoutElementsHashMap.capacity;
    hashItemPrevious :int32_t= -1;
    hashItemIndex :int32_t= clay_context.layoutElementsHashMap.internalArray[hashBucket];
    while hashItemIndex != -1 { // Just replace collision, not a big deal - leave it up to the end user
        hashItem := Array_Get(*clay_context.layoutElementsHashMapInternal, hashItemIndex);
        if (hashItem.elementId.id == elementId.id) { // Collision - resolve based on generation
            item.nextIndex = hashItem.nextIndex;
            if (hashItem.generation <= clay_context.generation) { // First collision - assume this is the "same" element
                hashItem.appearedThisFrame = hashItem.generation < clay_context.generation;
                hashItem.elementId = elementId; // Make sure to copy this across. If the stringId reference has changed, we should update the hash item to use the new one.
                hashItem.generation = clay_context.generation + 1;
                hashItem.layoutElement = layoutElement;
                hashItem.debugData.collision = false;
                hashItem.onHoverFunction = NULL;
                hashItem.hoverFunctionUserData = null;
            } else { // Multiple collisions this frame - two elements have the same ID
                clay_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
                    errorType = .CLAY_ERROR_TYPE_DUPLICATE_ID,
                    errorText = CLAY_STRING("An element with this ID was already previously declared during this layout."),
                    userData = clay_context.errorHandler.userData
                });
                if (clay_context.debugModeEnabled) {
                    hashItem.debugData.collision = true;
                }
            }
            return hashItem;
        }
        hashItemPrevious = hashItemIndex;
        hashItemIndex = hashItem.nextIndex;
    }

    indexToUse :int32_t= 0;
    if (clay_context.layoutElementsHashMapFreeList.length > 0) {
        indexToUse = Array_GetValue(*clay_context.layoutElementsHashMapFreeList, clay_context.layoutElementsHashMapFreeList.length - 1);
        clay_context.layoutElementsHashMapFreeList.length -= 1;
    } else {
        indexToUse = clay_context.layoutElementsHashMapInternal.length;
    }
    hashItem := Array_Set(*clay_context.layoutElementsHashMapInternal, indexToUse, item);
    if (hashItemPrevious != -1) {
        Array_Get(*clay_context.layoutElementsHashMapInternal, hashItemPrevious).nextIndex = cast(int32_t)indexToUse;
    } else {
        clay_context.layoutElementsHashMap.internalArray[hashBucket] = cast(int32_t)indexToUse;
    }
    return hashItem;
}

// Clay__AddRenderCommand :: (renderCommand : Clay_RenderCommand) -> void #foreign libclay;
Clay__AddRenderCommand :: (renderCommand : Clay_RenderCommand) {
    clay_context := Clay_GetCurrentContext();
    if (clay_context.renderCommands.length < clay_context.renderCommands.capacity - 1) {
        Array_Add(*clay_context.renderCommands, renderCommand);
    } else {
        if (!clay_context.booleanWarnings.maxRenderCommandsExceeded) {
            clay_context.booleanWarnings.maxRenderCommandsExceeded = true;
            clay_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
                errorType = .CLAY_ERROR_TYPE_ELEMENTS_CAPACITY_EXCEEDED,
                errorText = CLAY_STRING("Clay ran out of capacity while attempting to create render commands. This is usually caused by a large amount of wrapping text elements while close to the max element capacity. Try using Clay_SetMaxElementCount() with a higher value."),
                userData = clay_context.errorHandler.userData
            });
        }
    }
}

// Clay__GetElementSizing :: (element : *Clay_LayoutElement, xAxis : bool) -> Clay_SizingAxis #foreign libclay;
Clay__GetElementSizing :: (element : *Clay_LayoutElement, xAxis : bool) -> Clay_SizingAxis {
    if (element.isTextElement) {
        return Clay_SizingAxis.{};
    } else {
        return ifx xAxis then element.config.layout.sizing.width else element.config.layout.sizing.height;
    }
}

Clay_SetLayoutDimensions :: (dimensions : Clay_Dimensions) {
    clay_context := Clay_GetCurrentContext();
    clay_context.rootResizedLastFrame = !Clay__FloatEqual(clay_context.layoutDimensions.width, dimensions.width) || !Clay__FloatEqual(clay_context.layoutDimensions.height, dimensions.height);
    clay_context.layoutDimensions = dimensions;
}

Clay_GetLayoutDimensions :: () -> Clay_Dimensions {
    clay_context := Clay_GetCurrentContext();
    return clay_context.layoutDimensions;
}

// Clay__UpdateAspectRatioBox :: (layoutElement : *Clay_LayoutElement) -> void #foreign libclay;
Clay__UpdateAspectRatioBox :: (layoutElement : *Clay_LayoutElement) {
    if (layoutElement.config.aspectRatio.aspectRatio != 0) {
        if (layoutElement.dimensions.width == 0 && layoutElement.dimensions.height != 0) {
            layoutElement.dimensions.width = layoutElement.dimensions.height * layoutElement.config.aspectRatio.aspectRatio;
        } else if (layoutElement.dimensions.width != 0 && layoutElement.dimensions.height == 0) {
            layoutElement.dimensions.height = layoutElement.dimensions.width * (1 / layoutElement.config.aspectRatio.aspectRatio);
        }
    }
}

// Clay__SizeContainersAlongAxis :: (xAxis : bool, deltaTime : float, textElementsOut : *Clay__int32_tArray, aspectRatioElementsOut : *Clay__int32_tArray) -> void #foreign libclay;
Clay__SizeContainersAlongAxis :: (xAxis : bool, deltaTime : float, textElementsOut : *Clay__int32_tArray, aspectRatioElementsOut : *Clay__int32_tArray) {
    clay_context := Clay_GetCurrentContext();
    bfsBuffer := clay_context.layoutElementChildrenBuffer;
    resizableContainerBuffer := clay_context.openLayoutElementStack;
    for rootIndex : 0..clay_context.layoutElementTreeRoots.length-1 {
        bfsBuffer.length = 0;
        root := Array_Get(*clay_context.layoutElementTreeRoots, rootIndex);
        rootElement := Array_Get(*clay_context.layoutElements, cast(s32)root.layoutElementIndex);
        Array_Add(*bfsBuffer, cast(int32_t)root.layoutElementIndex);

        // Size floating containers to their parents
        if (rootElement.config.floating.attachTo != .CLAY_ATTACH_TO_NONE) {
            floatingElementConfig := *rootElement.config.floating;
            parentItem := Clay__GetHashMapItem(floatingElementConfig.parentId);
            if (parentItem && parentItem != DEFAULT_PTR(Clay_LayoutElementHashMapItem)) {
                parentLayoutElement := parentItem.layoutElement;
                if (rootElement.config.layout.sizing.width.type) == {
                case .CLAY__SIZING_TYPE_GROW;
                    rootElement.dimensions.width = parentLayoutElement.dimensions.width;
                case .CLAY__SIZING_TYPE_PERCENT;
                    rootElement.dimensions.width = parentLayoutElement.dimensions.width * rootElement.config.layout.sizing.width.size.percent;
                }
                if (rootElement.config.layout.sizing.height.type) == {
                case .CLAY__SIZING_TYPE_GROW;
                    rootElement.dimensions.height = parentLayoutElement.dimensions.height;
                case .CLAY__SIZING_TYPE_PERCENT;
                    rootElement.dimensions.height = parentLayoutElement.dimensions.height * rootElement.config.layout.sizing.height.size.percent;
                }
            }
        }

        if (rootElement.config.layout.sizing.width.type != .CLAY__SIZING_TYPE_PERCENT) {
            rootElement.dimensions.width = CLAY__MIN(CLAY__MAX(rootElement.dimensions.width, rootElement.config.layout.sizing.width.size.minMax.min), rootElement.config.layout.sizing.width.size.minMax.max);
        }
        if (rootElement.config.layout.sizing.height.type != .CLAY__SIZING_TYPE_PERCENT) {
            rootElement.dimensions.height = CLAY__MIN(CLAY__MAX(rootElement.dimensions.height, rootElement.config.layout.sizing.height.size.minMax.min), rootElement.config.layout.sizing.height.size.minMax.max);
        }

        {
            i :int32_t= 0;
            while i < bfsBuffer.length {
                defer i += 1;

                parentIndex := Array_GetValue(*bfsBuffer, i);
                parent := Array_Get(*clay_context.layoutElements, parentIndex);
                parentLayoutConfig := *parent.config.layout;
                growContainerCount :int32_t= 0;
                parentSize :float= ifx xAxis then parent.dimensions.width else parent.dimensions.height;
                parentPadding :float= cast(float)(ifx xAxis then (parentLayoutConfig.padding.left + parentLayoutConfig.padding.right) else (parentLayoutConfig.padding.top + parentLayoutConfig.padding.bottom));
                innerContentSize :float= 0;
                totalPaddingAndChildGaps :float= parentPadding;
                sizingAlongAxis :bool= (xAxis && parentLayoutConfig.layoutDirection == .CLAY_LEFT_TO_RIGHT) || (!xAxis && parentLayoutConfig.layoutDirection == .CLAY_TOP_TO_BOTTOM);
                resizableContainerBuffer.length = 0;
                parentChildGap :float= cast(float)parentLayoutConfig.childGap;
                isFirstChild :bool= true;

                for childOffset : 0..parent.children.length-1 {
                    childElementIndex :int32_t= parent.children.elements[childOffset];
                    childElement := Array_Get(*clay_context.layoutElements, childElementIndex);
                    childSizing := Clay__GetElementSizing(childElement, xAxis);
                    childSize :float= ifx xAxis then childElement.dimensions.width else childElement.dimensions.height;

                    if (textElementsOut && childElement.isTextElement) {
                        Array_Add(textElementsOut, childElementIndex);
                    } else if (childElement.children.length > 0) {
                        Array_Add(*bfsBuffer, childElementIndex);
                    }

                    if (!childElement.isTextElement && aspectRatioElementsOut && childElement.config.aspectRatio.aspectRatio != 0) {
                        Array_Add(aspectRatioElementsOut, childElementIndex);
                    }

                    // Note: setting isFirstChild = false is skipped here
                    if (childElement.exiting) {
                        continue;
                    }

                    if (childSizing.type != .CLAY__SIZING_TYPE_PERCENT
                        && childSizing.type != .CLAY__SIZING_TYPE_FIXED
                        && (!childElement.isTextElement || childElement.textConfig.wrapMode == .CLAY_TEXT_WRAP_WORDS)
                        // && (xAxis || !Clay__ElementHasConfig(childElement, CLAY__ELEMENT_CONFIG_TYPE_ASPECT))
                    ) {
                        Array_Add(*resizableContainerBuffer, childElementIndex);
                    }

                    if (sizingAlongAxis) {
                        innerContentSize += (ifx childSizing.type == .CLAY__SIZING_TYPE_PERCENT then 0 else childSize);
                        if (childSizing.type == .CLAY__SIZING_TYPE_GROW) {
                            growContainerCount += 1;
                        }
                        if (!isFirstChild) {
                            innerContentSize += parentChildGap; // For children after index 0, the childAxisOffset is the gap from the previous child
                            totalPaddingAndChildGaps += parentChildGap;
                        }
                    } else {
                        innerContentSize = CLAY__MAX(childSize, innerContentSize);
                    }
                    isFirstChild = false;
                }

                // Expand percentage containers to size
                for childOffset : 0..parent.children.length-1 {
                    childElementIndex :int32_t= parent.children.elements[childOffset];
                    childElement := Array_Get(*clay_context.layoutElements, childElementIndex);
                    childSizing := Clay__GetElementSizing(childElement, xAxis);
                    childSize :*float= ifx xAxis then *childElement.dimensions.width else *childElement.dimensions.height;
                    if (childSizing.type == .CLAY__SIZING_TYPE_PERCENT) {
                        childSize.* = (parentSize - totalPaddingAndChildGaps) * childSizing.size.percent;
                        if (sizingAlongAxis) {
                            innerContentSize += childSize.*;
                        }
                        Clay__UpdateAspectRatioBox(childElement);
                    }
                }

                if (sizingAlongAxis) {
                    sizeToDistribute :float= parentSize - parentPadding - innerContentSize;
                    // The content is too large, compress the children as much as possible
                    if (sizeToDistribute < 0) {
                        // If the parent clips content in this axis direction, don't compress children, just leave them alone
                        if (((xAxis && parent.config.clip.horizontal) || (!xAxis && parent.config.clip.vertical))) {
                            continue;
                        }
                        // Scrolling containers preferentially compress before others
                        while (sizeToDistribute < -CLAY__EPSILON && resizableContainerBuffer.length > 0) {
                            largest :float= 0;
                            secondLargest :float= 0;
                            widthToAdd :float= sizeToDistribute;
                            for childIndex : 0..resizableContainerBuffer.length-1 {
                                child := Array_Get(*clay_context.layoutElements, Array_GetValue(*resizableContainerBuffer, childIndex));
                                childSize :float= ifx xAxis then child.dimensions.width else child.dimensions.height;
                                if (Clay__FloatEqual(childSize, largest)) { continue; }
                                if (childSize > largest) {
                                    secondLargest = largest;
                                    largest = childSize;
                                }
                                if (childSize < largest) {
                                    secondLargest = CLAY__MAX(secondLargest, childSize);
                                    widthToAdd = secondLargest - largest;
                                }
                            }

                            widthToAdd = CLAY__MAX(widthToAdd, sizeToDistribute / resizableContainerBuffer.length);

                            {
                                childIndex := 0;
                                while childIndex < resizableContainerBuffer.length {
                                    defer childIndex += 1;

                                    child := Array_Get(*clay_context.layoutElements, Array_GetValue(*resizableContainerBuffer, cast(s32)childIndex));
                                    childSize :*float= ifx xAxis then *child.dimensions.width else *child.dimensions.height;
                                    minSize :float= ifx xAxis then child.minDimensions.width else child.minDimensions.height;
                                    previousWidth :float= childSize.*;
                                    if (Clay__FloatEqual(childSize.*, largest)) {
                                        childSize.* += widthToAdd;
                                        if (childSize.* <= minSize) {
                                            childSize.* = minSize;
                                            Array_RemoveSwapback(*resizableContainerBuffer, cast(s32)childIndex);
                                            childIndex -= 1;
                                        }
                                        sizeToDistribute -= (childSize.* - previousWidth);
                                    }
                                }
                            }
                        }
                    // The content is too small, allow SIZING_GROW containers to expand
                    } else if (sizeToDistribute > 0 && growContainerCount > 0) {
                        {
                            childIndex := 0;
                            while childIndex < resizableContainerBuffer.length {
                                defer childIndex += 1;

                                child := Array_Get(*clay_context.layoutElements, Array_GetValue(*resizableContainerBuffer, cast(s32)childIndex));
                                childSizing := Clay__GetElementSizing(child, xAxis).type;
                                if (childSizing != .CLAY__SIZING_TYPE_GROW) {
                                    Array_RemoveSwapback(*resizableContainerBuffer, cast(s32)childIndex);
                                    childIndex -= 1;
                                }
                            }
                        }

                        while (sizeToDistribute > CLAY__EPSILON && resizableContainerBuffer.length > 0) {
                            smallest :float= CLAY__MAXFLOAT;
                            secondSmallest :float= CLAY__MAXFLOAT;
                            widthToAdd :float= sizeToDistribute;
                            for childIndex : 0..resizableContainerBuffer.length-1 {
                                child := Array_Get(*clay_context.layoutElements, Array_GetValue(*resizableContainerBuffer, childIndex));
                                childSize :float= ifx xAxis then child.dimensions.width else child.dimensions.height;
                                if (Clay__FloatEqual(childSize, smallest)) { continue; }
                                if (childSize < smallest) {
                                    secondSmallest = smallest;
                                    smallest = childSize;
                                }
                                if (childSize > smallest) {
                                    secondSmallest = CLAY__MIN(secondSmallest, childSize);
                                    widthToAdd = secondSmallest - smallest;
                                }
                            }

                            widthToAdd = CLAY__MIN(widthToAdd, sizeToDistribute / resizableContainerBuffer.length);

                            {
                                childIndex := 0;
                                while childIndex < resizableContainerBuffer.length {
                                    defer childIndex += 1;

                                    child := Array_Get(*clay_context.layoutElements, Array_GetValue(*resizableContainerBuffer, cast(s32)childIndex));
                                    childSize :*float= ifx xAxis then *child.dimensions.width else *child.dimensions.height;
                                    childSizing := Clay__GetElementSizing(child, xAxis);
                                    maxSize :float= childSizing.size.minMax.max;
                                    previousWidth :float= childSize.*;
                                    if (Clay__FloatEqual(childSize.*, smallest)) {
                                        childSize.* += widthToAdd;
                                        if (childSize.* >= maxSize) {
                                            childSize.* = maxSize;
                                            Array_RemoveSwapback(*resizableContainerBuffer, cast(s32)childIndex);
                                            childIndex -= 1;
                                        }
                                        sizeToDistribute -= (childSize.* - previousWidth);
                                    }
                                }
                            }
                        }
                    }
                // Sizing along the non layout axis ("off axis")
                } else {
                    for childOffset : 0..resizableContainerBuffer.length-1 {
                        childElement := Array_Get(*clay_context.layoutElements, Array_GetValue(*resizableContainerBuffer, childOffset));
                        childSizing := Clay__GetElementSizing(childElement, xAxis);
                        minSize :float= ifx xAxis then childElement.minDimensions.width else childElement.minDimensions.height;
                        childSize :*float= ifx xAxis then *childElement.dimensions.width else *childElement.dimensions.height;

                        maxSize :float= parentSize - parentPadding;
                        // If we're laying out the children of a scroll panel, grow containers expand to the size of the inner content, not the outer container
                        if (((xAxis && parent.config.clip.horizontal) || (!xAxis && parent.config.clip.vertical))) {
                            maxSize = CLAY__MAX(maxSize, innerContentSize);
                        }
                        if (childSizing.type == .CLAY__SIZING_TYPE_GROW) {
                            childSize.* = CLAY__MIN(maxSize, childSizing.size.minMax.max);
                        }
                        childSize.* = CLAY__MAX(minSize, CLAY__MIN(childSize.*, maxSize));
                    }
                }
            }
        }

    }
}

// Clay__CalculateFinalLayout :: (deltaTime : float, useStoredBoundingBoxes : bool, generateRenderCommands : bool) -> void #foreign libclay;
Clay__CalculateFinalLayout :: (deltaTime : float, useStoredBoundingBoxes : bool, generateRenderCommands : bool) {
    CLAY__SPACECHAR := CLAY_STRING(" ");

    clay_context := Clay_GetCurrentContext();

    // Calculate sizing along the X axis
    textElements := clay_context.openClipElementStack;
    textElements.length = 0;
    aspectRatioElements := clay_context.reusableElementIndexBuffer;
    aspectRatioElements.length = 0;
    Clay__SizeContainersAlongAxis(true, deltaTime, *textElements, *aspectRatioElements);

    // Wrap text
    for textElementIndex : 0..textElements.length-1 {
        element := Array_Get(*clay_context.layoutElements, Array_GetValue(*textElements, textElementIndex));
        textElementData := *element.textElementData;
        //                                                                                                    V suspicioous
        textElementData.wrappedLines = Clay__WrappedTextLineArraySlice.{length = 0, internalArray = *clay_context.wrappedTextLines.internalArray[clay_context.wrappedTextLines.length]};
        containerElement := Array_Get(*clay_context.layoutElements, Array_GetValue(*textElements, textElementIndex));
        measureTextCacheItem := Clay__MeasureTextCached(*textElementData.text, *containerElement.textConfig);
        lineWidth :float= 0;
        lineHeight :float= ifx containerElement.textConfig.lineHeight > 0 then cast(float)containerElement.textConfig.lineHeight else textElementData.preferredDimensions.height;
        lineLengthChars :int32_t= 0;
        lineStartOffset :int32_t= 0;
        if (!measureTextCacheItem.containsNewlines && textElementData.preferredDimensions.width <= containerElement.dimensions.width) {
            Array_Add(*clay_context.wrappedTextLines, Clay__WrappedTextLine.{containerElement.dimensions,  textElementData.text});
            textElementData.wrappedLines.length += 1;
            continue;
        }
        func := Clay_GetMeasureTextFunction();
        // print("test, f = %, userData = %\n", func, clay_context.measureTextUserData);
        // {
        //     userdata := cast(*Raylib_MeasureText_User_Data)clay_context.measureTextUserData;
        //     print("%\n", userdata.jai_context.*);
        // }
        spaceWidth :float= func(Clay_StringSlice.{length = 1, chars = CLAY__SPACECHAR.chars, baseChars = CLAY__SPACECHAR.chars}, *containerElement.textConfig, clay_context.measureTextUserData).width;
        // print("end\n");
        wordIndex :int32_t= measureTextCacheItem.measuredWordsStartIndex;
        while (wordIndex != -1) {
            if (clay_context.wrappedTextLines.length > clay_context.wrappedTextLines.capacity - 1) {
                break;
            }
            measuredWord := Array_Get(*clay_context.measuredWords, wordIndex);
            // Only word on the line is too large, just render it anyway
            if (lineLengthChars == 0 && lineWidth + measuredWord.width > containerElement.dimensions.width) {
                Array_Add(*clay_context.wrappedTextLines, Clay__WrappedTextLine.{.{measuredWord.width, lineHeight}, .{length = measuredWord.length, chars = *textElementData.text.chars[measuredWord.startOffset]}});
                textElementData.wrappedLines.length += 1;
                wordIndex = measuredWord.next;
                lineStartOffset = measuredWord.startOffset + measuredWord.length;
            }
            // measuredWord.length == 0 means a newline character
            else if (measuredWord.length == 0 || lineWidth + measuredWord.width > containerElement.dimensions.width) {
                // Wrapped text lines list has overflowed, just render out the line
                finalCharIsSpace :bool= textElementData.text.chars[CLAY__MAX(lineStartOffset + lineLengthChars - 1, 0)] == #char" ";
                Array_Add(*clay_context.wrappedTextLines, Clay__WrappedTextLine.{.{lineWidth + (ifx finalCharIsSpace then -spaceWidth else 0), lineHeight}, .{length = xx(lineLengthChars + (ifx finalCharIsSpace then -1 else 0)), chars = *textElementData.text.chars[lineStartOffset]}});
                textElementData.wrappedLines.length += 1;
                if (lineLengthChars == 0 || measuredWord.length == 0) {
                    wordIndex = measuredWord.next;
                }
                lineWidth = 0;
                lineLengthChars = 0;
                lineStartOffset = measuredWord.startOffset;
            } else {
                lineWidth += measuredWord.width + containerElement.textConfig.letterSpacing;
                lineLengthChars += measuredWord.length;
                wordIndex = measuredWord.next;
            }
        }
        if (lineLengthChars > 0) {
            Array_Add(*clay_context.wrappedTextLines, Clay__WrappedTextLine.{.{lineWidth - containerElement.textConfig.letterSpacing, lineHeight}, .{length = lineLengthChars, chars = *textElementData.text.chars[lineStartOffset]}});
            textElementData.wrappedLines.length += 1;
        }
        containerElement.dimensions.height = lineHeight * cast(float)textElementData.wrappedLines.length;
    }

    // Scale vertical heights according to aspect ratio
    for i : 0..aspectRatioElements.length-1 {
        aspectElement := Array_Get(*clay_context.layoutElements, Array_GetValue(*aspectRatioElements, i));
        aspectElement.dimensions.height = (1 / aspectElement.config.aspectRatio.aspectRatio) * aspectElement.dimensions.width;
        aspectElement.config.layout.sizing.height.size.minMax.max = aspectElement.dimensions.height;
    }

    // Propagate effect of text wrapping, aspect scaling etc. on height of parents
    dfsBuffer := clay_context.layoutElementTreeNodeArray1;
    dfsBuffer.length = 0;
    for i : 0..clay_context.layoutElementTreeRoots.length-1 {
        root := Array_Get(*clay_context.layoutElementTreeRoots, i);
        clay_context.treeNodeVisited.internalArray[dfsBuffer.length] = false;
        Array_Add(*dfsBuffer, Clay__LayoutElementTreeNode.{layoutElement = Array_Get(*clay_context.layoutElements, cast(s32)root.layoutElementIndex)});
    }
    while (dfsBuffer.length > 0) {
        currentElementTreeNode := Array_Get(*dfsBuffer, cast(s32)dfsBuffer.length - 1);
        currentElement := currentElementTreeNode.layoutElement;
        if (!clay_context.treeNodeVisited.internalArray[dfsBuffer.length - 1]) {
            clay_context.treeNodeVisited.internalArray[dfsBuffer.length - 1] = true;
            // If the element has no children or is the container for a text element, don't bother inspecting it
            if (currentElement.isTextElement || currentElement.children.length == 0) {
                dfsBuffer.length -= 1;
                continue;
            }
            // Add the children to the DFS buffer (needs to be pushed in reverse so that stack traversal is in correct layout order)
            for i : 0..currentElement.children.length-1 {
                clay_context.treeNodeVisited.internalArray[dfsBuffer.length] = false;
                Array_Add(*dfsBuffer, Clay__LayoutElementTreeNode.{layoutElement = Array_Get(*clay_context.layoutElements, currentElement.children.elements[i])});
            }
            continue;
        }
        dfsBuffer.length -= 1;

        // DFS node has been visited, this is on the way back up to the root
        layoutConfig := *currentElement.config.layout;
        if (layoutConfig.layoutDirection == .CLAY_LEFT_TO_RIGHT) {
            // Resize any parent containers that have grown in height along their non layout axis
            for j : 0..currentElement.children.length-1 {
                childElement := Array_Get(*clay_context.layoutElements, currentElement.children.elements[j]);
                childHeightWithPadding := CLAY__MAX(childElement.dimensions.height + layoutConfig.padding.top + layoutConfig.padding.bottom, currentElement.dimensions.height);
                currentElement.dimensions.height = CLAY__MIN(CLAY__MAX(childHeightWithPadding, layoutConfig.sizing.height.size.minMax.min), layoutConfig.sizing.height.size.minMax.max);
            }
        } else if (layoutConfig.layoutDirection == .CLAY_TOP_TO_BOTTOM) {
            // Resizing along the layout axis
            contentHeight := cast(float)(layoutConfig.padding.top + layoutConfig.padding.bottom);
            for j : 0..currentElement.children.length-1 {
                childElement := Array_Get(*clay_context.layoutElements, currentElement.children.elements[j]);
                contentHeight += childElement.dimensions.height;
            }
            contentHeight += cast(float)(CLAY__MAX(currentElement.children.length - 1, 0) * layoutConfig.childGap);
            currentElement.dimensions.height = CLAY__MIN(CLAY__MAX(contentHeight, layoutConfig.sizing.height.size.minMax.min), layoutConfig.sizing.height.size.minMax.max);
        }
    }

    // Calculate sizing along the Y axis
    Clay__SizeContainersAlongAxis(false, deltaTime, NULL, NULL);

    // Scale horizontal widths according to aspect ratio
    for i : 0..aspectRatioElements.length-1 {
        aspectElement := Array_Get(*clay_context.layoutElements, Array_GetValue(*aspectRatioElements, i));
        aspectElement.dimensions.width = aspectElement.config.aspectRatio.aspectRatio * aspectElement.dimensions.height;
    }

    // Sort tree roots by z-index
    sortMax := clay_context.layoutElementTreeRoots.length - 1;
    while (sortMax > 0) { // todo dumb bubble sort
        for i : 0..sortMax-1 {
            current := Array_Get(*clay_context.layoutElementTreeRoots, i).*;
            next := Array_Get(*clay_context.layoutElementTreeRoots, i + 1).*;
            if (next.zIndex < current.zIndex) {
                Array_Set(*clay_context.layoutElementTreeRoots, i, next);
                Array_Set(*clay_context.layoutElementTreeRoots, i + 1, current);
            }
        }
        sortMax -= 1;
    }

    // Calculate final positions and generate render commands
    clay_context.renderCommands.length = 0;
    dfsBuffer.length = 0;

    for rootIndex : 0..clay_context.layoutElementTreeRoots.length-1 {
        dfsBuffer.length = 0;
        root := Array_Get(*clay_context.layoutElementTreeRoots, rootIndex);
        rootElement := Array_Get(*clay_context.layoutElements, cast(s32)root.layoutElementIndex);
        rootPosition : Clay_Vector2;
        parentHashMapItem := Clay__GetHashMapItem(root.parentId);
        // Position root floating containers
        if (rootElement.config.floating.attachTo != .CLAY_ATTACH_TO_NONE && parentHashMapItem) {
            config := *rootElement.config.floating;
            rootDimensions := rootElement.dimensions;
            parentBoundingBox := parentHashMapItem.boundingBox;
            // Set X position
            targetAttachPosition : Clay_Vector2;
            if #complete config.attachPoints.parent == {
            case .CLAY_ATTACH_POINT_LEFT_TOP; #through;
            case .CLAY_ATTACH_POINT_LEFT_CENTER; #through;
            case .CLAY_ATTACH_POINT_LEFT_BOTTOM; targetAttachPosition.x = parentBoundingBox.x;
            case .CLAY_ATTACH_POINT_CENTER_TOP; #through;
            case .CLAY_ATTACH_POINT_CENTER_CENTER; #through;
            case .CLAY_ATTACH_POINT_CENTER_BOTTOM; targetAttachPosition.x = parentBoundingBox.x + (parentBoundingBox.width / 2);
            case .CLAY_ATTACH_POINT_RIGHT_TOP; #through;
            case .CLAY_ATTACH_POINT_RIGHT_CENTER; #through;
            case .CLAY_ATTACH_POINT_RIGHT_BOTTOM; targetAttachPosition.x = parentBoundingBox.x + parentBoundingBox.width;
            }
            if #complete config.attachPoints.element == {
            case .CLAY_ATTACH_POINT_LEFT_TOP; #through;
            case .CLAY_ATTACH_POINT_LEFT_CENTER; #through;
            case .CLAY_ATTACH_POINT_LEFT_BOTTOM; // nothing
            case .CLAY_ATTACH_POINT_CENTER_TOP; #through;
            case .CLAY_ATTACH_POINT_CENTER_CENTER; #through;
            case .CLAY_ATTACH_POINT_CENTER_BOTTOM; targetAttachPosition.x -= (rootDimensions.width / 2);
            case .CLAY_ATTACH_POINT_RIGHT_TOP; #through;
            case .CLAY_ATTACH_POINT_RIGHT_CENTER; #through;
            case .CLAY_ATTACH_POINT_RIGHT_BOTTOM; targetAttachPosition.x -= rootDimensions.width;
            }
            if #complete config.attachPoints.parent == { // I know I could merge the x and y switch statements, but this is easier to read
            case .CLAY_ATTACH_POINT_LEFT_TOP; #through;
            case .CLAY_ATTACH_POINT_RIGHT_TOP; #through;
            case .CLAY_ATTACH_POINT_CENTER_TOP; targetAttachPosition.y = parentBoundingBox.y;
            case .CLAY_ATTACH_POINT_LEFT_CENTER; #through;
            case .CLAY_ATTACH_POINT_CENTER_CENTER; #through;
            case .CLAY_ATTACH_POINT_RIGHT_CENTER; targetAttachPosition.y = parentBoundingBox.y + (parentBoundingBox.height / 2);
            case .CLAY_ATTACH_POINT_LEFT_BOTTOM; #through;
            case .CLAY_ATTACH_POINT_CENTER_BOTTOM; #through;
            case .CLAY_ATTACH_POINT_RIGHT_BOTTOM; targetAttachPosition.y = parentBoundingBox.y + parentBoundingBox.height;
            }
            if #complete config.attachPoints.element == {
            case .CLAY_ATTACH_POINT_LEFT_TOP; #through;
            case .CLAY_ATTACH_POINT_RIGHT_TOP; #through;
            case .CLAY_ATTACH_POINT_CENTER_TOP; // nothing
            case .CLAY_ATTACH_POINT_LEFT_CENTER; #through;
            case .CLAY_ATTACH_POINT_CENTER_CENTER; #through;
            case .CLAY_ATTACH_POINT_RIGHT_CENTER; targetAttachPosition.y -= (rootDimensions.height / 2);
            case .CLAY_ATTACH_POINT_LEFT_BOTTOM; #through;
            case .CLAY_ATTACH_POINT_CENTER_BOTTOM; #through;
            case .CLAY_ATTACH_POINT_RIGHT_BOTTOM; targetAttachPosition.y -= rootDimensions.height;
            }
            targetAttachPosition.x += config.offset.x;
            targetAttachPosition.y += config.offset.y;
            rootPosition = targetAttachPosition;
        }
        if (root.clipElementId) {
            clipHashMapItem := Clay__GetHashMapItem(root.clipElementId);
            if (clipHashMapItem && !Clay__ElementIsOffscreen(*clipHashMapItem.boundingBox)) {
                // Floating elements that are attached to scrolling contents won't be correctly positioned if external scroll handling is enabled, fix here
                if (clay_context.externalScrollHandlingEnabled) {
                    if (clipHashMapItem.layoutElement.config.clip.horizontal) {
                        rootPosition.x += clipHashMapItem.layoutElement.config.clip.childOffset.x;
                    }
                    if (clipHashMapItem.layoutElement.config.clip.vertical) {
                        rootPosition.y += clipHashMapItem.layoutElement.config.clip.childOffset.y;
                    }
                }
                if (generateRenderCommands) {
                    Clay__AddRenderCommand(Clay_RenderCommand.{
                        boundingBox = clipHashMapItem.boundingBox,
                        userData = null,
                        id = Clay__HashNumber(rootElement.id, rootElement.children.length + 10).id, // TODO need a better strategy for managing derived ids
                        zIndex = root.zIndex,
                        commandType = .CLAY_RENDER_COMMAND_TYPE_SCISSOR_START,
                    });
                }
            }
        }
        Array_Add(*dfsBuffer, Clay__LayoutElementTreeNode.{layoutElement = rootElement, position = rootPosition, nextChildOffset = .{x = cast(float)rootElement.config.layout.padding.left, y = cast(float)rootElement.config.layout.padding.top}});

        clay_context.treeNodeVisited.internalArray[0] = false;
        while (dfsBuffer.length > 0) {
            currentElementTreeNode := Array_Get(*dfsBuffer, cast(s32)dfsBuffer.length - 1);
            currentElement := currentElementTreeNode.layoutElement;
            layoutConfig := ifx currentElement.isTextElement then *CLAY_LAYOUT_DEFAULT else *currentElement.config.layout;
            scrollOffset : Clay_Vector2;

            // DFS is returning back upwards
            if (clay_context.treeNodeVisited.internalArray[dfsBuffer.length - 1]) {
                if (currentElement.isTextElement) {
                    dfsBuffer.length -= 1;
                    continue;
                }
                currentElementData := Clay__GetHashMapItem(currentElement.id);
                if (generateRenderCommands && !Clay__ElementIsOffscreen(*currentElementData.boundingBox)) {
                    // DFS is returning upwards backwards
                    closeClipElement := false;
                    if (currentElement.config.clip.horizontal || currentElement.config.clip.vertical) {
                        closeClipElement = true;
                        for i : 0..clay_context.scrollContainerDatas.length-1 {
                            mapping := Array_Get(*clay_context.scrollContainerDatas, i);
                            if (mapping.layoutElement == currentElement) {
                                scrollOffset = currentElement.config.clip.childOffset;
                                if (clay_context.externalScrollHandlingEnabled) {
                                    scrollOffset = Clay_Vector2.{};
                                }
                                break;
                            }
                        }
                    }

                    if (Clay__BorderHasAnyWidth(*currentElement.config.border)) {
                        currentElementBoundingBox := currentElementData.boundingBox;
                        borderConfig := *currentElement.config.border;
                        renderCommand := Clay_RenderCommand.{
                            boundingBox = currentElementBoundingBox,
                            renderData = .{border = .{
                                color = borderConfig.color,
                                cornerRadius = currentElement.config.cornerRadius,
                                width = borderConfig.width
                            }},
                            userData = currentElement.config.userData,
                            id = Clay__HashNumber(currentElement.id, currentElement.children.length).id,
                            commandType = .CLAY_RENDER_COMMAND_TYPE_BORDER,
                        };
                        Clay__AddRenderCommand(renderCommand);
                        if (borderConfig.width.betweenChildren > 0 && borderConfig.color.a > 0) {
                            halfGap :float= cast(float)layoutConfig.childGap / 2;
                            halfWidth :float= cast(float)borderConfig.width.betweenChildren / 2;
                            borderOffset := Clay_Vector2.{cast(float)layoutConfig.padding.left - halfGap, cast(float)layoutConfig.padding.top - halfGap };
                            if (layoutConfig.layoutDirection == .CLAY_LEFT_TO_RIGHT) {
                                for i : 0..currentElement.children.length-1 {
                                    childElement := Array_Get(*clay_context.layoutElements, currentElement.children.elements[i]);
                                    if (i > 0) {
                                        Clay__AddRenderCommand(Clay_RenderCommand.{
                                            boundingBox = .{currentElementBoundingBox.x + borderOffset.x + scrollOffset.x - halfWidth, currentElementBoundingBox.y + scrollOffset.y, cast(float)borderConfig.width.betweenChildren, currentElement.dimensions.height },
                                            renderData = .{rectangle = .{
                                                backgroundColor = borderConfig.color,
                                            }},
                                            userData = currentElement.config.userData,
                                            id = Clay__HashNumber(currentElement.id, currentElement.children.length + 1 + i).id,
                                            commandType = .CLAY_RENDER_COMMAND_TYPE_RECTANGLE,
                                        });
                                    }
                                    borderOffset.x += (childElement.dimensions.width + cast(float)layoutConfig.childGap);
                                }
                            } else {
                                for i : 0..currentElement.children.length-1 {
                                    childElement := Array_Get(*clay_context.layoutElements, currentElement.children.elements[i]);
                                    if (i > 0) {
                                        Clay__AddRenderCommand(Clay_RenderCommand.{
                                            boundingBox = .{currentElementBoundingBox.x + scrollOffset.x, currentElementBoundingBox.y + borderOffset.y + scrollOffset.y - halfWidth, currentElement.dimensions.width, cast(float)borderConfig.width.betweenChildren },
                                            renderData = .{rectangle = .{
                                                backgroundColor = borderConfig.color,
                                            }},
                                            userData = currentElement.config.userData,
                                            id = Clay__HashNumber(currentElement.id, currentElement.children.length + 1 + i).id,
                                            commandType = .CLAY_RENDER_COMMAND_TYPE_RECTANGLE,
                                        });
                                    }
                                    borderOffset.y += (childElement.dimensions.height + cast(float)layoutConfig.childGap);
                                }
                            }
                        }
                    }
                    if (currentElement.config.overlayColor.a > 0) {
                        renderCommand := Clay_RenderCommand.{
                            userData = currentElement.config.userData,
                            id = currentElement.id,
                            zIndex = root.zIndex,
                            commandType = .CLAY_RENDER_COMMAND_TYPE_OVERLAY_COLOR_END,
                        };
                        Clay__AddRenderCommand(renderCommand);
                    }
                    // This exists because the scissor needs to end _after_ borders between elements
                    if (closeClipElement) {
                        Clay__AddRenderCommand(Clay_RenderCommand.{
                            id = Clay__HashNumber(currentElement.id, rootElement.children.length + 11).id,
                            commandType = .CLAY_RENDER_COMMAND_TYPE_SCISSOR_END,
                        });
                    }
                }

                dfsBuffer.length -= 1;
                continue;
            }

            // This will only be run a single time for each element in downwards DFS order
            clay_context.treeNodeVisited.internalArray[dfsBuffer.length - 1] = true;
            currentElementBoundingBox := Clay_BoundingBox.{currentElementTreeNode.position.x, currentElementTreeNode.position.y, currentElement.dimensions.width, currentElement.dimensions.height};
            scrollContainerData :*Clay__ScrollContainerDataInternal= CLAY__NULL;
            if (!currentElement.isTextElement) {
                if (useStoredBoundingBoxes && currentElement.config.transition.handler) {
                    found :bool= false;
                    for j : 0..clay_context.transitionDatas.length-1 {
                        transitionData := Array_Get(*clay_context.transitionDatas, j);
                        if (transitionData.elementId == currentElement.id) {
                            found = true;
                            if (transitionData.state != .CLAY_TRANSITION_STATE_IDLE) {
                                if ((transitionData.activeProperties & .CLAY_TRANSITION_PROPERTY_X) != 0) currentElementBoundingBox.x = transitionData.currentState.boundingBox.x;
                                if ((transitionData.activeProperties & .CLAY_TRANSITION_PROPERTY_Y) != 0) currentElementBoundingBox.y = transitionData.currentState.boundingBox.y;
                                if ((transitionData.activeProperties & .CLAY_TRANSITION_PROPERTY_WIDTH) != 0) currentElementBoundingBox.width = transitionData.currentState.boundingBox.width;
                                if ((transitionData.activeProperties & .CLAY_TRANSITION_PROPERTY_HEIGHT) != 0) currentElementBoundingBox.height = transitionData.currentState.boundingBox.height;
                            }
                            break;
                        }
                    }
                    // An exiting element that completed its transition this frame - skip tree
                    if (!found && currentElement.config.transition.exit.setFinalState) {
                        dfsBuffer.length -= 1;
                        continue;
                    }
                }
                if (currentElement.config.floating.attachTo != .CLAY_ATTACH_TO_NONE) {
                    floatingElementConfig := *currentElement.config.floating;
                    expand := floatingElementConfig.expand;
                    currentElementBoundingBox.x -= expand.width;
                    currentElementBoundingBox.width += expand.width * 2;
                    currentElementBoundingBox.y -= expand.height;
                    currentElementBoundingBox.height += expand.height * 2;
                }

                // Apply scroll offsets to container
                if (currentElement.config.clip.horizontal || currentElement.config.clip.vertical) {
                    // This linear scan could theoretically be slow under very strange conditions, but I can't imagine a real UI with more than a few 10's of scroll containers
                    for i : 0..clay_context.scrollContainerDatas.length-1 {
                        mapping := Array_Get(*clay_context.scrollContainerDatas, i);
                        if (mapping.layoutElement == currentElement) {
                            scrollContainerData = mapping;
                            mapping.boundingBox = currentElementBoundingBox;
                            scrollOffset = currentElement.config.clip.childOffset;
                            if (clay_context.externalScrollHandlingEnabled) {
                                scrollOffset = Clay_Vector2.{};
                            }
                            break;
                        }
                    }
                }
            }

            offscreen :bool= Clay__ElementIsOffscreen(*currentElementBoundingBox);

            // Generate render commands for current element
            if (generateRenderCommands && !offscreen) {
                if (currentElement.isTextElement) {
                    textElementConfig := *currentElement.textConfig;
                    naturalLineHeight :float= currentElement.textElementData.preferredDimensions.height;
                    finalLineHeight :float= ifx textElementConfig.lineHeight > 0 then cast(float)textElementConfig.lineHeight else naturalLineHeight;
                    lineHeightOffset :float= (finalLineHeight - naturalLineHeight) / 2;
                    yPosition :float= lineHeightOffset;
                    for lineIndex : 0..currentElement.textElementData.wrappedLines.length-1 {
                        wrappedLine := Array_Slice_Get(*currentElement.textElementData.wrappedLines, lineIndex);
                        if (wrappedLine.line.length == 0) {
                            yPosition += finalLineHeight;
                            continue;
                        }
                        offset :float= (currentElementBoundingBox.width - wrappedLine.dimensions.width);
                        if (textElementConfig.textAlignment == .CLAY_TEXT_ALIGN_LEFT) {
                            offset = 0;
                        }
                        if (textElementConfig.textAlignment == .CLAY_TEXT_ALIGN_CENTER) {
                            offset /= 2;
                        }
                        Clay__AddRenderCommand(Clay_RenderCommand.{
                            boundingBox = .{currentElementBoundingBox.x + offset, currentElementBoundingBox.y + yPosition, wrappedLine.dimensions.width, wrappedLine.dimensions.height},
                            renderData = .{text = .{
                                stringContents = Clay_StringSlice.{length = wrappedLine.line.length, chars = wrappedLine.line.chars, baseChars = currentElement.textElementData.text.chars},
                                textColor = textElementConfig.textColor,
                                fontId = textElementConfig.fontId,
                                fontSize = textElementConfig.fontSize,
                                letterSpacing = textElementConfig.letterSpacing,
                                lineHeight = textElementConfig.lineHeight,
                            }},
                            userData = textElementConfig.userData,
                            id = Clay__HashNumber(cast(u32)lineIndex, currentElement.id).id,
                            zIndex = root.zIndex,
                            commandType = .CLAY_RENDER_COMMAND_TYPE_TEXT,
                        });
                        yPosition += finalLineHeight;

                        if (!clay_context.disableCulling && (currentElementBoundingBox.y + yPosition > clay_context.layoutDimensions.height)) {
                            break;
                        }
                    }
                } else {
                    if (currentElement.config.overlayColor.a > 0) {
                        renderCommand := Clay_RenderCommand.{
                            renderData = .{
                                overlayColor = .{color = currentElement.config.overlayColor }
                            },
                            userData = currentElement.config.userData,
                            id = currentElement.id,
                            zIndex = root.zIndex,
                            commandType = .CLAY_RENDER_COMMAND_TYPE_OVERLAY_COLOR_START,
                        };
                        Clay__AddRenderCommand(renderCommand);
                    }
                    if (currentElement.config.image.imageData) {
                        renderCommand := Clay_RenderCommand.{
                            boundingBox = currentElementBoundingBox,
                            renderData = .{
                                image = .{
                                    backgroundColor = currentElement.config.backgroundColor,
                                    cornerRadius = currentElement.config.cornerRadius,
                                    imageData = currentElement.config.image.imageData,
                                }
                            },
                            userData = currentElement.config.userData,
                            id = currentElement.id,
                            zIndex = root.zIndex,
                            commandType = .CLAY_RENDER_COMMAND_TYPE_IMAGE,
                        };
                        Clay__AddRenderCommand(renderCommand);
                    }
                    if (currentElement.config.custom.customData) {
                        renderCommand := Clay_RenderCommand.{
                            boundingBox = currentElementBoundingBox,
                            renderData = .{
                                custom = .{
                                    backgroundColor = currentElement.config.backgroundColor,
                                    cornerRadius = currentElement.config.cornerRadius,
                                    customData = currentElement.config.custom.customData,
                                }
                            },
                            userData = currentElement.config.userData,
                            id = currentElement.id,
                            zIndex = root.zIndex,
                            commandType = .CLAY_RENDER_COMMAND_TYPE_CUSTOM,
                        };
                        Clay__AddRenderCommand(renderCommand);
                    }
                    if (currentElement.config.clip.horizontal || currentElement.config.clip.vertical) {
                        renderCommand := Clay_RenderCommand.{
                            boundingBox = currentElementBoundingBox,
                            renderData = .{
                                clip = .{
                                    horizontal = currentElement.config.clip.horizontal,
                                    vertical = currentElement.config.clip.vertical,
                                }
                            },
                            userData = currentElement.config.userData,
                            id = currentElement.id,
                            zIndex = root.zIndex,
                            commandType = .CLAY_RENDER_COMMAND_TYPE_SCISSOR_START,
                        };
                        Clay__AddRenderCommand(renderCommand);
                    }
                    if (currentElement.config.backgroundColor.a > 0) {
                        renderCommand := Clay_RenderCommand.{
                            boundingBox = currentElementBoundingBox,
                            renderData = .{rectangle = .{
                                backgroundColor = currentElement.config.backgroundColor,
                                cornerRadius = currentElement.config.cornerRadius,
                            }},
                            userData = currentElement.config.userData,
                            id = currentElement.id,
                            zIndex = root.zIndex,
                            commandType = .CLAY_RENDER_COMMAND_TYPE_RECTANGLE,
                        };
                        Clay__AddRenderCommand(renderCommand);
                    }
                }
            }

            hashMapItem := Clay__GetHashMapItem(currentElement.id);
            hashMapItem.boundingBox = currentElementBoundingBox;

            if (currentElement.isTextElement) continue;

            // Setup positions for child elements and add to DFS buffer ----------

            // On-axis alignment
            contentSizeCurrent : Clay_Dimensions;
            if (layoutConfig.layoutDirection == .CLAY_LEFT_TO_RIGHT) {
                for i : 0..cast(int)currentElement.children.length-1 {
                    // print("% / %\n", i, currentElement.children.length);
                    childElement := Array_Get(*clay_context.layoutElements, currentElement.children.elements[i]);
                    if (childElement.exiting) continue;
                    contentSizeCurrent.width += childElement.dimensions.width;
                    contentSizeCurrent.height = CLAY__MAX(contentSizeCurrent.height, childElement.dimensions.height);
                }
                contentSizeCurrent.width += cast(float)(CLAY__MAX(currentElement.children.length - 1, 0) * layoutConfig.childGap);
                extraSpace :float= currentElement.dimensions.width - cast(float)(layoutConfig.padding.left + layoutConfig.padding.right) - contentSizeCurrent.width;
                if (layoutConfig.childAlignment.x) == {
                case .CLAY_ALIGN_X_LEFT; extraSpace = 0;
                case .CLAY_ALIGN_X_CENTER; extraSpace /= 2;
                }
                extraSpace = CLAY__MAX(extraSpace, 0);
                currentElementTreeNode.nextChildOffset.x += extraSpace;
            } else if (layoutConfig.layoutDirection == .CLAY_TOP_TO_BOTTOM) {
                for i : 0..cast(int)currentElement.children.length-1 {
                    childElement := Array_Get(*clay_context.layoutElements, currentElement.children.elements[i]);
                    if (childElement.exiting) continue;
                    contentSizeCurrent.width = CLAY__MAX(contentSizeCurrent.width, childElement.dimensions.width);
                    contentSizeCurrent.height += childElement.dimensions.height;
                }
                contentSizeCurrent.height += cast(float)(CLAY__MAX(currentElement.children.length - 1, 0) * layoutConfig.childGap);
                extraSpace :float= currentElement.dimensions.height - cast(float)(layoutConfig.padding.top + layoutConfig.padding.bottom) - contentSizeCurrent.height;
                if (layoutConfig.childAlignment.y) == {
                case .CLAY_ALIGN_Y_TOP; extraSpace = 0;
                case .CLAY_ALIGN_Y_CENTER; extraSpace /= 2;
                }
                extraSpace = CLAY__MAX(extraSpace, 0);
                currentElementTreeNode.nextChildOffset.y += extraSpace;
            }

            if (scrollContainerData) {
                scrollContainerData.contentSize = Clay_Dimensions.{contentSizeCurrent.width + cast(float)(layoutConfig.padding.left + layoutConfig.padding.right), contentSizeCurrent.height + cast(float)(layoutConfig.padding.top + layoutConfig.padding.bottom)};
            }

            // Add children to the DFS buffer
            dfsBuffer.length += currentElement.children.length;
            for i : 0..cast(int)currentElement.children.length-1 {
                // print("% / %\n", i, currentElement.children.length);
                childElement := Array_Get(*clay_context.layoutElements, currentElement.children.elements[i]);
                childMapItem := Clay__GetHashMapItem(childElement.id);
                // Alignment along non layout axis
                if (layoutConfig.layoutDirection == .CLAY_LEFT_TO_RIGHT) {
                    currentElementTreeNode.nextChildOffset.y = cast(float)currentElement.config.layout.padding.top;
                    whiteSpaceAroundChild := currentElement.dimensions.height - cast(float)(layoutConfig.padding.top + layoutConfig.padding.bottom) - childElement.dimensions.height;
                    if (layoutConfig.childAlignment.y) == {
                    case .CLAY_ALIGN_Y_TOP;
                    case .CLAY_ALIGN_Y_CENTER; currentElementTreeNode.nextChildOffset.y += whiteSpaceAroundChild / 2;
                    case .CLAY_ALIGN_Y_BOTTOM; currentElementTreeNode.nextChildOffset.y += whiteSpaceAroundChild;
                    }
                } else {
                    currentElementTreeNode.nextChildOffset.x = cast(float)currentElement.config.layout.padding.left;
                    whiteSpaceAroundChild :float= currentElement.dimensions.width - cast(float)(layoutConfig.padding.left + layoutConfig.padding.right) - childElement.dimensions.width;
                    if (layoutConfig.childAlignment.x) == {
                    case .CLAY_ALIGN_X_LEFT;
                    case .CLAY_ALIGN_X_CENTER; currentElementTreeNode.nextChildOffset.x += whiteSpaceAroundChild / 2;
                    case .CLAY_ALIGN_X_RIGHT; currentElementTreeNode.nextChildOffset.x += whiteSpaceAroundChild;
                    }
                }

                childPosition := Clay_Vector2.{
                    currentElementBoundingBox.x + currentElementTreeNode.nextChildOffset.x + scrollOffset.x,
                    currentElementBoundingBox.y + currentElementTreeNode.nextChildOffset.y + scrollOffset.y,
                };

                // DFS buffer elements need to be added in reverse because stack traversal happens backwards
                newNodeIndex :uint32_t= xx(dfsBuffer.length - 1 - i);
                dfsBuffer.internalArray[newNodeIndex] = Clay__LayoutElementTreeNode.{
                    layoutElement = childElement,
                    position = Clay_Vector2.{ childPosition.x, childPosition.y },
                    nextChildOffset = .{x = cast(float)childElement.config.layout.padding.left, y = cast(float)childElement.config.layout.padding.top },
                };
                clay_context.treeNodeVisited.internalArray[newNodeIndex] = false;

                // Update parent offsets
                if (!childElement.exiting) {
                    if (layoutConfig.layoutDirection == .CLAY_LEFT_TO_RIGHT) {
                        currentElementTreeNode.nextChildOffset.x += childElement.dimensions.width + cast(float)layoutConfig.childGap;
                    } else {
                        currentElementTreeNode.nextChildOffset.y += childElement.dimensions.height + cast(float)layoutConfig.childGap;
                    }
                }
            }
        }

        if (root.clipElementId) {
            clipHashMapItem := Clay__GetHashMapItem(root.clipElementId);
            if (clipHashMapItem && !Clay__ElementIsOffscreen(*clipHashMapItem.boundingBox)) {
                Clay__AddRenderCommand(Clay_RenderCommand.{id = Clay__HashNumber(rootElement.id, rootElement.children.length + 11).id, commandType = .CLAY_RENDER_COMMAND_TYPE_SCISSOR_END});
            }
        }
    }
}

// Clay_ApplyTransitionedPropertiesToElement :: (currentElement : *Clay_LayoutElement, properties : Clay_TransitionProperty, currentTransitionData : Clay_TransitionData, boundingBox : *Clay_BoundingBox, reparented : bool) -> void #foreign libclay;
Clay_ApplyTransitionedPropertiesToElement :: (currentElement : *Clay_LayoutElement, properties : Clay_TransitionProperty, currentTransitionData : Clay_TransitionData, boundingBox : *Clay_BoundingBox, reparented : bool) {
    if (properties & .CLAY_TRANSITION_PROPERTY_WIDTH) {
        if (!reparented) {
            currentElement.dimensions.width = currentTransitionData.boundingBox.width;
            currentElement.config.layout.sizing.width = CLAY_SIZING_FIXED(currentTransitionData.boundingBox.width);
        } else {
            boundingBox.width = currentTransitionData.boundingBox.width;
        }
    }
    if (properties & .CLAY_TRANSITION_PROPERTY_HEIGHT) {
        if (!reparented) {
            currentElement.dimensions.height = currentTransitionData.boundingBox.height;
            currentElement.config.layout.sizing.height = CLAY_SIZING_FIXED(currentTransitionData.boundingBox.height);
        } else {
            boundingBox.height = currentTransitionData.boundingBox.height;
        }
    }
    if (properties & .CLAY_TRANSITION_PROPERTY_X) {
        boundingBox.x = currentTransitionData.boundingBox.x;
    }
    if (properties & .CLAY_TRANSITION_PROPERTY_Y) {
        boundingBox.y = currentTransitionData.boundingBox.y;
    }
    if (properties & .CLAY_TRANSITION_PROPERTY_OVERLAY_COLOR) {
        currentElement.config.overlayColor = currentTransitionData.overlayColor;
    }
    if (properties & .CLAY_TRANSITION_PROPERTY_BACKGROUND_COLOR) {
        currentElement.config.backgroundColor = currentTransitionData.backgroundColor;
    }
    if (properties & .CLAY_TRANSITION_PROPERTY_BORDER_COLOR) {
        currentElement.config.border.color = currentTransitionData.borderColor;
    }
    if (properties & .CLAY_TRANSITION_PROPERTY_BORDER_WIDTH) {
        currentElement.config.border.width = currentTransitionData.borderWidth;
    }
}

// Clay__FloatEqual :: (left : float, right : float) -> bool #foreign libclay;
Clay__FloatEqual :: (left : float, right : float) -> bool {
    subtracted := left - right;
    return subtracted < CLAY__EPSILON && subtracted > -CLAY__EPSILON;
}


// HandleDebugViewCloseButtonInteraction :: (elementId : Clay_ElementId, pointerInfo : Clay_PointerData, userData : *void) -> void #foreign libclay;
HandleDebugViewCloseButtonInteraction :: (elementId : Clay_ElementId, pointerInfo : Clay_PointerData, userData : *void) #c_call {
    clay_context := Clay_GetCurrentContext();
    if (pointerInfo.state == .CLAY_POINTER_DATA_PRESSED_THIS_FRAME) {
        clay_context.debugModeEnabled = false;
    }
}

// Clay__ElementIsOffscreen :: (boundingBox : *Clay_BoundingBox) -> bool #foreign libclay;
Clay__ElementIsOffscreen :: (boundingBox : *Clay_BoundingBox) -> bool {
    clay_context := Clay_GetCurrentContext();
    if (clay_context.disableCulling) {
        return false;
    }

    return (boundingBox.x > cast(float)clay_context.layoutDimensions.width) ||
           (boundingBox.y > cast(float)clay_context.layoutDimensions.height) ||
           (boundingBox.x + boundingBox.width < 0) ||
           (boundingBox.y + boundingBox.height < 0);
}

// Clay__RenderElementConfigTypeLabel :: (label : Clay_String, color : Clay_Color, offscreen : bool) -> void #foreign libclay;
Clay__RenderElementConfigTypeLabel :: (label : Clay_String, color : Clay_Color, offscreen : bool) {
    backgroundColor := color;
    backgroundColor.a = 90;
    CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{padding = .{8, 8, 2, 2}}, backgroundColor = backgroundColor, cornerRadius = CLAY_CORNER_RADIUS(4), border = .{color = color, width = .{1, 1, 1, 1, 0}}}, #code {
        CLAY_TEXT(label, CLAY_TEXT_CONFIG(.{textColor = ifx offscreen then CLAY__DEBUGVIEW_COLOR_3 else CLAY__DEBUGVIEW_COLOR_4, fontSize = 16}));
    });
}


Clay__RenderDebugLayoutElementsList :: (initialRootsLength : int32_t, highlightedRowIndex : int32_t) -> Clay__RenderDebugLayoutData {
    clay_context := Clay_GetCurrentContext();
    dfsBuffer := clay_context.reusableElementIndexBuffer;
    Clay__DebugView_ScrollViewItemLayoutConfig := Clay__GetDebugView_ScrollViewItemLayoutConfig();
    Clay__DebugView_ScrollViewItemLayoutConfig.* = Clay_LayoutConfig.{sizing = .{height = CLAY_SIZING_FIXED(CLAY__DEBUGVIEW_ROW_HEIGHT)}, childGap = 6, childAlignment = .{y = .CLAY_ALIGN_Y_CENTER}};
    layoutData : Clay__RenderDebugLayoutData;

    highlightedElementId :uint32_t= 0;

    for rootIndex : 0..cast(int)initialRootsLength-1 {
        dfsBuffer.length = 0;
        root := Array_Get(*clay_context.layoutElementTreeRoots, cast(s32)rootIndex);
        Array_Add(*dfsBuffer, cast(int32_t)root.layoutElementIndex);
        clay_context.treeNodeVisited.internalArray[0] = false;
        if (rootIndex > 0) {
            CLAY(CLAY_IDI("Clay__DebugView_EmptyRowOuter", cast(u32)rootIndex), .{layout = .{sizing = .{width = CLAY_SIZING_GROW(0)}, padding = .{CLAY__DEBUGVIEW_INDENT_WIDTH / 2, 0, 0, 0}}}, #code {
                CLAY(CLAY_IDI("Clay__DebugView_EmptyRow", cast(u32)rootIndex), .{layout = .{sizing = .{width = CLAY_SIZING_GROW(0), height = CLAY_SIZING_FIXED(cast(float)CLAY__DEBUGVIEW_ROW_HEIGHT)}}, border = .{color = CLAY__DEBUGVIEW_COLOR_3, width = .{top = 1}}}, #code {});
            });
            layoutData.rowCount += 1;
        }

        while (dfsBuffer.length > 0) {
            currentElementIndex :int32_t= Array_GetValue(*dfsBuffer, cast(s32)dfsBuffer.length - 1);
            currentElement := Array_Get(*clay_context.layoutElements, cast(s32)currentElementIndex);
            if (clay_context.treeNodeVisited.internalArray[dfsBuffer.length - 1]) {
                if (!currentElement.isTextElement && currentElement.children.length > 0) {
                    Clay__CloseElement();
                    Clay__CloseElement();
                    Clay__CloseElement();
                }
                dfsBuffer.length -= 1;
                continue;
            }

            if (currentElement.exiting) { // TODO there is a duplicate ID problem with exiting elements
                dfsBuffer.length -= 1;
                continue;
            }

            if (highlightedRowIndex == layoutData.rowCount) {
                if (clay_context.pointerInfo.state == .CLAY_POINTER_DATA_PRESSED_THIS_FRAME) {
                    clay_context.debugSelectedElementId = currentElement.id;
                }
                highlightedElementId = currentElement.id;
            }

            clay_context.treeNodeVisited.internalArray[dfsBuffer.length - 1] = true;
            currentElementData := Clay__GetHashMapItem(currentElement.id);
            offscreen :bool= Clay__ElementIsOffscreen(*currentElementData.boundingBox);
            if (clay_context.debugSelectedElementId == currentElement.id) {
                layoutData.selectedElementRowIndex = layoutData.rowCount;
            }
            CLAY(CLAY_IDI("Clay__DebugView_ElementOuter", currentElement.id), Clay_ElementDeclaration.{layout = Clay__DebugView_ScrollViewItemLayoutConfig}, #code {
                // Collapse icon / button
                if (!(currentElement.isTextElement || currentElement.children.length == 0)) {
                    CLAY(CLAY_IDI("Clay__DebugView_CollapseElement", currentElement.id), {
                        layout = .{sizing = .{CLAY_SIZING_FIXED(16), CLAY_SIZING_FIXED(16)}, childAlignment = .{.CLAY_ALIGN_X_CENTER, .CLAY_ALIGN_Y_CENTER}},
                        cornerRadius = CLAY_CORNER_RADIUS(4),
                        border = .{color = CLAY__DEBUGVIEW_COLOR_3, width = .{1, 1, 1, 1, 0}},
                    }, #code {
                        CLAY_TEXT(ifx (currentElementData && currentElementData.debugData.collapsed) then CLAY_STRING("+") else CLAY_STRING("-"), CLAY_TEXT_CONFIG(.{textColor = CLAY__DEBUGVIEW_COLOR_4, fontSize = 16}));
                    });
                } else { // Square dot for empty containers
                    CLAY_AUTO_ID(.{layout = .{sizing = .{CLAY_SIZING_FIXED(16), CLAY_SIZING_FIXED(16)}, childAlignment = .{.CLAY_ALIGN_X_CENTER, .CLAY_ALIGN_Y_CENTER}}}, #code {
                        CLAY_AUTO_ID(.{layout = .{sizing = .{CLAY_SIZING_FIXED(8), CLAY_SIZING_FIXED(8)}}, backgroundColor = CLAY__DEBUGVIEW_COLOR_3, cornerRadius = CLAY_CORNER_RADIUS(2)}, #code {});
                    });
                }
                // Collisions and offscreen info
                if (currentElementData) {
                    if (currentElementData.debugData.collision) {
                        CLAY_AUTO_ID(.{layout = .{padding = .{8, 8, 2, 2}}, border = .{color = .{177, 147, 8, 255}, width = .{1, 1, 1, 1, 0}}}, #code {
                            CLAY_TEXT(CLAY_STRING("Duplicate ID"), CLAY_TEXT_CONFIG(.{textColor = CLAY__DEBUGVIEW_COLOR_3, fontSize = 16}));
                        });
                    }
                    if (offscreen) {
                        CLAY_AUTO_ID(.{layout = .{padding = .{8, 8, 2, 2}}, border = .{color = CLAY__DEBUGVIEW_COLOR_3, width = .{1, 1, 1, 1, 0}}}, #code {
                            CLAY_TEXT(CLAY_STRING("Offscreen"), CLAY_TEXT_CONFIG(.{textColor = CLAY__DEBUGVIEW_COLOR_3, fontSize = 16}));
                        });
                    }
                }
                if (currentElementData.elementId.stringId.length > 0) {
                    CLAY_AUTO_ID(.{}, #code {
                        textConfig := ifx offscreen then Clay_TextElementConfig.{textColor = CLAY__DEBUGVIEW_COLOR_3, fontSize = 16} else Clay__GetDebugView_TextNameConfig().*;
                        CLAY_TEXT(currentElementData.elementId.stringId, textConfig);
                        if (currentElementData.elementId.offset != 0) {
                            CLAY_TEXT(CLAY_STRING(" ("), textConfig);
                            CLAY_TEXT(Clay__IntToString(cast(int32_t)currentElementData.elementId.offset), textConfig);
                            CLAY_TEXT(CLAY_STRING(")"), textConfig);
                        }
                    });
                }
                if (currentElement.isTextElement) {
                    Clay__RenderElementConfigTypeLabel(CLAY_STRING("Text"), Clay_Color.{105,210,231,255}, offscreen);
                } else {
                    if (currentElement.config.backgroundColor.a > 0) {
                        config := Clay__DebugGetElementConfigTypeLabel(.CLAY__ELEMENT_CONFIG_TYPE_BACKGROUND_COLOR);
                        Clay__RenderElementConfigTypeLabel(config.label, config.color, offscreen);
                    }
                    if (currentElement.config.overlayColor.a > 0) {
                        config := Clay__DebugGetElementConfigTypeLabel(.CLAY__ELEMENT_CONFIG_TYPE_OVERLAY_COLOR);
                        Clay__RenderElementConfigTypeLabel(config.label, config.color, offscreen);
                    }
                    if (!Clay__MemCmp(cast(*char)*currentElement.config.cornerRadius, cast(*char)DEFAULT_PTR(Clay_CornerRadius), size_of(Clay_CornerRadius))) {
                        config := Clay__DebugGetElementConfigTypeLabel(.CLAY__ELEMENT_CONFIG_TYPE_CORNER_RADIUS);
                        Clay__RenderElementConfigTypeLabel(config.label, config.color, offscreen);
                    }
                    if (currentElement.config.aspectRatio.aspectRatio != 0) {
                        config := Clay__DebugGetElementConfigTypeLabel(.CLAY__ELEMENT_CONFIG_TYPE_ASPECT);
                        Clay__RenderElementConfigTypeLabel(config.label, config.color, offscreen);
                    }
                    if (currentElement.config.image.imageData) {
                        config := Clay__DebugGetElementConfigTypeLabel(.CLAY__ELEMENT_CONFIG_TYPE_IMAGE);
                        Clay__RenderElementConfigTypeLabel(config.label, config.color, offscreen);
                    }
                    if (currentElement.config.floating.attachTo != .CLAY_ATTACH_TO_NONE) {
                        config := Clay__DebugGetElementConfigTypeLabel(.CLAY__ELEMENT_CONFIG_TYPE_FLOATING);
                        Clay__RenderElementConfigTypeLabel(config.label, config.color, offscreen);
                    }
                    if (currentElement.config.clip.horizontal || currentElement.config.clip.vertical) {
                        config := Clay__DebugGetElementConfigTypeLabel(.CLAY__ELEMENT_CONFIG_TYPE_CLIP);
                        Clay__RenderElementConfigTypeLabel(config.label, config.color, offscreen);
                    }
                    if (Clay__BorderHasAnyWidth(*currentElement.config.border)) {
                        config := Clay__DebugGetElementConfigTypeLabel(.CLAY__ELEMENT_CONFIG_TYPE_BORDER);
                        Clay__RenderElementConfigTypeLabel(config.label, config.color, offscreen);
                    }
                    if (currentElement.config.custom.customData) {
                        config := Clay__DebugGetElementConfigTypeLabel(.CLAY__ELEMENT_CONFIG_TYPE_CUSTOM);
                        Clay__RenderElementConfigTypeLabel(config.label, config.color, offscreen);
                    }
                }
            });

            // Render the text contents below the element as a non-interactive row
            if (currentElement.isTextElement) {
                layoutData.rowCount += 1;
                textElementData := *currentElement.textElementData;
                rawTextConfig := ifx offscreen then Clay_TextElementConfig.{textColor = CLAY__DEBUGVIEW_COLOR_3, fontSize = 16} else Clay__GetDebugView_TextNameConfig().*;
                CLAY_AUTO_ID(.{layout = .{sizing = .{height = CLAY_SIZING_FIXED(CLAY__DEBUGVIEW_ROW_HEIGHT)}, childAlignment = .{y = .CLAY_ALIGN_Y_CENTER}}}, #code {
                    CLAY_AUTO_ID(.{layout = .{sizing = .{width = CLAY_SIZING_FIXED(CLAY__DEBUGVIEW_INDENT_WIDTH + 16)}}}, #code {});
                    CLAY_TEXT(CLAY_STRING("\""), rawTextConfig);
                    CLAY_TEXT(ifx textElementData.text.length > 40 then (Clay_String.{length = 40, chars = textElementData.text.chars}) else textElementData.text, rawTextConfig);
                    if (textElementData.text.length > 40) {
                        CLAY_TEXT(CLAY_STRING("..."), rawTextConfig);
                    }
                    CLAY_TEXT(CLAY_STRING("\""), rawTextConfig);
                });
            } else if (currentElement.children.length > 0) {
                Clay__OpenElement();
                Clay__ConfigureOpenElement(Clay_ElementDeclaration.{layout = .{padding = .{left = 8}}});
                Clay__OpenElement();
                Clay__ConfigureOpenElement(Clay_ElementDeclaration.{layout = .{padding = .{left = CLAY__DEBUGVIEW_INDENT_WIDTH}}, border = .{color = CLAY__DEBUGVIEW_COLOR_3, width = .{left = 1}}});
                Clay__OpenElement();
                Clay__ConfigureOpenElement(Clay_ElementDeclaration.{layout = .{layoutDirection = .CLAY_TOP_TO_BOTTOM}});
            }

            layoutData.rowCount += 1;
            if (!(currentElement.isTextElement || (currentElementData && currentElementData.debugData.collapsed))) {
                for < i : 0..cast(int)currentElement.children.length-1 {
                    Array_Add(*dfsBuffer, currentElement.children.elements[i]);
                    clay_context.treeNodeVisited.internalArray[dfsBuffer.length - 1] = false; // TODO needs to be ranged checked
                }
            }
        }
    }

    if (clay_context.pointerInfo.state == .CLAY_POINTER_DATA_PRESSED_THIS_FRAME) {
        collapseButtonId := Clay__HashString(CLAY_STRING("Clay__DebugView_CollapseElement"), 0);
        for < i : 0..cast(s32)clay_context.pointerOverIds.length-1 {
            elementId := Array_Get(*clay_context.pointerOverIds, i);
            if (elementId.baseId == collapseButtonId.baseId) {
                highlightedItem := Clay__GetHashMapItem(elementId.offset);
                highlightedItem.debugData.collapsed = !highlightedItem.debugData.collapsed;
                break;
            }
        }
    }

    if (highlightedElementId) {
        CLAY(CLAY_ID("Clay__DebugView_ElementHighlight"), Clay_ElementDeclaration.{layout = .{sizing = .{CLAY_SIZING_GROW(0), CLAY_SIZING_GROW(0)}}, floating = .{parentId = highlightedElementId, zIndex = 32767, pointerCaptureMode = .CLAY_POINTER_CAPTURE_MODE_PASSTHROUGH, attachTo = .CLAY_ATTACH_TO_ELEMENT_WITH_ID}}, #code {
            CLAY(CLAY_ID("Clay__DebugView_ElementHighlightRectangle"), .{layout = .{sizing = .{CLAY_SIZING_GROW(0), CLAY_SIZING_GROW(0)}}, backgroundColor = Clay__GetdebugViewHighlightColor()}, #code {});
        });
    }
    return layoutData;
}

// Clay__IntToString :: (integer : int32_t) -> Clay_String #foreign libclay;
Clay__IntToString :: (integer : int32_t) -> Clay_String {
    if (integer == 0) {
        return Clay_String.{length = 1, chars = "0"};
    }
    clay_context := Clay_GetCurrentContext();
    chars := cast(*char)(clay_context.dynamicStringData.internalArray + clay_context.dynamicStringData.length);
    length :int32_t= 0;
    sign :int32_t= integer;

    if (integer < 0) {
        integer = -integer;
    }
    while (integer > 0) {
        chars[length] = cast(char)(integer % 10 + #char"0");
        length += 1;
        integer /= 10;
    }

    if (sign < 0) {
        chars[length] = #char"-";
        length += 1;
    }

    // Reverse the string to get the correct order
    {
        j := 0;
        k := length - 1;
        while j < k {
            defer { j += 1; k -= 1; }
            temp := chars[j];
            chars[j] = chars[k];
            chars[k] = temp;
        }
    }

    clay_context.dynamicStringData.length += length;
    return Clay_String.{length = length, chars = chars};
}

// Clay__RenderDebugLayoutSizing :: (sizing : Clay_SizingAxis, infoTextConfig : Clay_TextElementConfig) -> void #foreign libclay;
Clay__RenderDebugLayoutSizing :: (sizing : Clay_SizingAxis, infoTextConfig : Clay_TextElementConfig) {
    sizingLabel := CLAY_STRING("GROW");
    if (sizing.type == .CLAY__SIZING_TYPE_FIT) {
        sizingLabel = CLAY_STRING("FIT");
    } else if (sizing.type == .CLAY__SIZING_TYPE_PERCENT) {
        sizingLabel = CLAY_STRING("PERCENT");
    } else if (sizing.type == .CLAY__SIZING_TYPE_FIXED) {
        sizingLabel = CLAY_STRING("FIXED");
    }
    CLAY_TEXT(sizingLabel, infoTextConfig);
    if (sizing.type == .CLAY__SIZING_TYPE_GROW || sizing.type == .CLAY__SIZING_TYPE_FIT || sizing.type == .CLAY__SIZING_TYPE_FIXED) {
        CLAY_TEXT(CLAY_STRING("("), infoTextConfig);
        if (sizing.size.minMax.min != 0) {
            CLAY_TEXT(CLAY_STRING("min: "), infoTextConfig);
            CLAY_TEXT(Clay__IntToString(cast(s32)sizing.size.minMax.min), infoTextConfig);
            if (sizing.size.minMax.max != CLAY__MAXFLOAT) {
                CLAY_TEXT(CLAY_STRING(", "), infoTextConfig);
            }
        }
        if (sizing.size.minMax.max != CLAY__MAXFLOAT) {
            CLAY_TEXT(CLAY_STRING("max: "), infoTextConfig);
            CLAY_TEXT(Clay__IntToString(cast(s32)sizing.size.minMax.max), infoTextConfig);
        }
        CLAY_TEXT(CLAY_STRING(")"), infoTextConfig);
    } else if (sizing.type == .CLAY__SIZING_TYPE_PERCENT) {
        CLAY_TEXT(CLAY_STRING("("), infoTextConfig);
        CLAY_TEXT(Clay__IntToString(cast(s32)(sizing.size.percent * 100)), infoTextConfig);
        CLAY_TEXT(CLAY_STRING("%)"), infoTextConfig);
    }
}

// Clay__DebugViewRenderElementConfigHeader :: (elementId : Clay_String, type : Clay__DebugElementConfigType) -> void #foreign libclay;
Clay__DebugViewRenderElementConfigHeader :: (elementId : Clay_String, type : Clay__DebugElementConfigType) {
    config := Clay__DebugGetElementConfigTypeLabel(type);
    backgroundColor := config.color;
    backgroundColor.a = 90;
    CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{padding = .{8, 8, 2, 2}}, backgroundColor = backgroundColor, cornerRadius = CLAY_CORNER_RADIUS(4), border = .{color = config.color, width = {1, 1, 1, 1, 0}}}, #code {
        CLAY_TEXT(config.label, CLAY_TEXT_CONFIG(.{textColor = CLAY__DEBUGVIEW_COLOR_4, fontSize = 16}));
    });
}

// Clay__RenderDebugViewColor :: (color : Clay_Color, textConfig : Clay_TextElementConfig) -> void #foreign libclay;
Clay__RenderDebugViewColor :: (color : Clay_Color, textConfig : Clay_TextElementConfig) {
    CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{childAlignment = .{y = .CLAY_ALIGN_Y_CENTER}}}, #code {
        CLAY_TEXT(CLAY_STRING("{ r: "), textConfig);
        CLAY_TEXT(Clay__IntToString(cast(s32)color.r), textConfig);
        CLAY_TEXT(CLAY_STRING(", g: "), textConfig);
        CLAY_TEXT(Clay__IntToString(cast(s32)color.g), textConfig);
        CLAY_TEXT(CLAY_STRING(", b: "), textConfig);
        CLAY_TEXT(Clay__IntToString(cast(s32)color.b), textConfig);
        CLAY_TEXT(CLAY_STRING(", a: "), textConfig);
        CLAY_TEXT(Clay__IntToString(cast(s32)color.a), textConfig);
        CLAY_TEXT(CLAY_STRING(" }"), textConfig);
        CLAY_AUTO_ID(.{layout = .{sizing = .{width = CLAY_SIZING_FIXED(10)}}}, #code {});
        CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{sizing = .{CLAY_SIZING_FIXED(CLAY__DEBUGVIEW_ROW_HEIGHT - 8), CLAY_SIZING_FIXED(CLAY__DEBUGVIEW_ROW_HEIGHT - 8)}}, backgroundColor = color, cornerRadius = CLAY_CORNER_RADIUS(4), border = .{color = CLAY__DEBUGVIEW_COLOR_4, width = .{1, 1, 1, 1, 0 }}}, #code {});
    });
}

// Clay__DebugGetElementConfigTypeLabel :: (type : Clay__DebugElementConfigType) -> Clay__DebugElementConfigTypeLabelConfig #foreign libclay;
Clay__DebugGetElementConfigTypeLabel :: (type : Clay__DebugElementConfigType) -> Clay__DebugElementConfigTypeLabelConfig {
    if #complete type == {
    case .CLAY__ELEMENT_CONFIG_TYPE_BACKGROUND_COLOR; return .{ CLAY_STRING("Background"), .{243, 134, 48, 255}};
    case .CLAY__ELEMENT_CONFIG_TYPE_OVERLAY_COLOR; return .{ CLAY_STRING("Overlay"), .{ 142, 129, 206,  255}};
    case .CLAY__ELEMENT_CONFIG_TYPE_CORNER_RADIUS; return .{CLAY_STRING("Radius"), .{239, 148, 157,  255 }};
    case .CLAY__ELEMENT_CONFIG_TYPE_TEXT; return .{ CLAY_STRING("Text"), .{105, 210, 231, 255}};
    case .CLAY__ELEMENT_CONFIG_TYPE_ASPECT; return .{ CLAY_STRING("Aspect"), .{101, 149, 194, 255}};
    case .CLAY__ELEMENT_CONFIG_TYPE_IMAGE; return .{ CLAY_STRING("Image"), .{121, 189, 154, 255}};
    case .CLAY__ELEMENT_CONFIG_TYPE_FLOATING; return .{ CLAY_STRING("Floating"), .{250, 105, 0, 255}};
    case .CLAY__ELEMENT_CONFIG_TYPE_CLIP; return .{CLAY_STRING("Scroll"), .{242,  196,  90,  255}};
    case .CLAY__ELEMENT_CONFIG_TYPE_BORDER; return .{CLAY_STRING("Border"), .{108,  91,  123,  255}};
    case .CLAY__ELEMENT_CONFIG_TYPE_CUSTOM; return .{ CLAY_STRING("Custom"), .{11, 72, 107, 255}};
    }
    return .{CLAY_STRING("Error"), .{0, 0, 0, 255}};
}

// Clay__RenderDebugViewCornerRadius :: (cornerRadius : Clay_CornerRadius, textConfig : Clay_TextElementConfig) -> void #foreign libclay;
Clay__RenderDebugViewCornerRadius :: (cornerRadius : Clay_CornerRadius, textConfig : Clay_TextElementConfig) {
    CLAY_AUTO_ID(.{layout = .{childAlignment = .{y = .CLAY_ALIGN_Y_CENTER}}}, #code {
        CLAY_TEXT(CLAY_STRING("{ topLeft: "), textConfig);
        CLAY_TEXT(Clay__IntToString(cast(s32)cornerRadius.topLeft), textConfig);
        CLAY_TEXT(CLAY_STRING(", topRight: "), textConfig);
        CLAY_TEXT(Clay__IntToString(cast(s32)cornerRadius.topRight), textConfig);
        CLAY_TEXT(CLAY_STRING(", bottomLeft: "), textConfig);
        CLAY_TEXT(Clay__IntToString(cast(s32)cornerRadius.bottomLeft), textConfig);
        CLAY_TEXT(CLAY_STRING(", bottomRight: "), textConfig);
        CLAY_TEXT(Clay__IntToString(cast(s32)cornerRadius.bottomRight), textConfig);
        CLAY_TEXT(CLAY_STRING(" }"), textConfig);
    });
}

// Clay__BorderHasAnyWidth :: (borderConfig : *Clay_BorderElementConfig) -> bool #foreign libclay;
Clay__BorderHasAnyWidth :: (borderConfig : *Clay_BorderElementConfig) -> bool {
    return borderConfig.width.betweenChildren > 0 || borderConfig.width.left > 0 || borderConfig.width.right > 0 || borderConfig.width.top > 0 || borderConfig.width.bottom > 0;
}

// Clay__GetDebugView_ScrollViewItemLayoutConfig :: () -> *Clay_LayoutConfig #foreign libclay;
Clay__GetDebugView_ScrollViewItemLayoutConfig :: () -> *Clay_LayoutConfig {
    return *__Clay__DebugView_ScrollViewItemLayoutConfig;
}

// Clay__GetdebugViewWidth :: () -> uint32_t #foreign;
Clay__GetdebugViewWidth :: () -> uint32_t {
    return __Clay__debugViewWidth;
}

// Clay__GetDebugView_TextNameConfig :: () -> *Clay_TextElementConfig #foreign libclay;
Clay__GetDebugView_TextNameConfig :: () -> *Clay_TextElementConfig {
    return *__Clay__DebugView_TextNameConfig;
}


// Clay__GetdebugViewHighlightColor :: () -> Clay_Color #foreign libclay;
Clay__GetdebugViewHighlightColor :: () -> Clay_Color {
    return __Clay__debugViewHighlightColor;
}

// Clay__GetdefaultMaxElementCount :: () -> int32_t #foreign;
Clay__GetdefaultMaxElementCount :: () -> int32_t {
    return __Clay__defaultMaxElementCount;
}

// Clay__GetdefaultMaxMeasureTextWordCacheCount :: () -> int32_t #foreign;
Clay__GetdefaultMaxMeasureTextWordCacheCount :: () -> int32_t {
    return __Clay__defaultMaxMeasureTextWordCacheCount;
}

Clay_SetMaxElementCount :: (maxElementCount : int32_t) {
    clay_context := Clay_GetCurrentContext();
    if (clay_context) {
        clay_context.maxElementCount = maxElementCount;
    } else {
        __Clay__defaultMaxElementCount = maxElementCount; // TODO: Fix this
        __Clay__defaultMaxMeasureTextWordCacheCount = maxElementCount * 2;
    }
}

Clay_SetMaxMeasureTextCacheWordCount :: (maxMeasureTextCacheWordCount : int32_t) {
    clay_context := Clay_GetCurrentContext();
    if (clay_context) {
        clay_context.maxMeasureTextCacheWordCount = maxMeasureTextCacheWordCount;
    } else {
        __Clay__defaultMaxMeasureTextWordCacheCount = maxMeasureTextCacheWordCount; // TODO: Fix this
    }
}


Clay_GetCurrentContext :: () -> *Clay_Context #no_context {
    return __Clay__currentContext;
}
Clay_SetCurrentContext :: (clay_context : *Clay_Context) {
    __Clay__currentContext = clay_context;
}

// TODO port SIMD code
// Clay__HashData :: (data : *uint8_t, length : size_t) -> uint64_t #foreign libclay;
Clay__HashData :: (data : *uint8_t, length : size_t) -> uint64_t {
    hash :uint64_t= 0;

    for i : 0..length-1 {
        hash += data[i];
        hash += (hash << 10);
        hash ^= (hash >> 6);
    }
    return hash;
}

// Clay__RenderDebugView :: () -> void #foreign libclay;
Clay__RenderDebugView :: () {
    clay_context := Clay_GetCurrentContext();
    closeButtonId := Clay__HashString(CLAY_STRING("Clay__DebugViewTopHeaderCloseButtonOuter"), 0);
    if (clay_context.pointerInfo.state == .CLAY_POINTER_DATA_PRESSED_THIS_FRAME) {
        for i : 0..clay_context.pointerOverIds.length-1 {
            elementId := Array_Get(*clay_context.pointerOverIds, i);
            if (elementId.id == closeButtonId.id) {
                clay_context.debugModeEnabled = false;
                return;
            }
        }
    }

    initialRootsLength := clay_context.layoutElementTreeRoots.length;
    initialElementsLength := clay_context.layoutElements.length;
    infoTextConfig := CLAY_TEXT_CONFIG({textColor = CLAY__DEBUGVIEW_COLOR_4, fontSize = 16, wrapMode = .CLAY_TEXT_WRAP_NONE });
    infoTitleConfig := CLAY_TEXT_CONFIG({textColor = CLAY__DEBUGVIEW_COLOR_3, fontSize = 16, wrapMode = .CLAY_TEXT_WRAP_NONE });
    scrollId := Clay__HashString(CLAY_STRING("Clay__DebugViewOuterScrollPane"), 0);
    scrollYOffset :float= 0;
    pointerInDebugView :bool= clay_context.pointerInfo.position.y < clay_context.layoutDimensions.height - 300;
    for i : 0..clay_context.scrollContainerDatas.length-1 {
        scrollContainerData := Array_Get(*clay_context.scrollContainerDatas, i);
        if (scrollContainerData.elementId == scrollId.id) {
            if (!clay_context.externalScrollHandlingEnabled) {
                scrollYOffset = scrollContainerData.scrollPosition.y;
            } else {
                pointerInDebugView = clay_context.pointerInfo.position.y + scrollContainerData.scrollPosition.y < clay_context.layoutDimensions.height - 300;
            }
            break;
        }
    }
    highlightedRow :int32_t= ifx pointerInDebugView
            then cast(int32_t)((clay_context.pointerInfo.position.y - scrollYOffset) / cast(float)CLAY__DEBUGVIEW_ROW_HEIGHT) - 1
            else -1;
    if (clay_context.pointerInfo.position.x < clay_context.layoutDimensions.width - cast(float)Clay__GetdebugViewWidth()) {
        highlightedRow = -1;
    }
    layoutData : Clay__RenderDebugLayoutData;
    CLAY(CLAY_ID("Clay__DebugView"), Clay_ElementDeclaration.{
        layout = .{sizing = .{CLAY_SIZING_FIXED(cast(float)Clay__GetdebugViewWidth()), CLAY_SIZING_FIXED(clay_context.layoutDimensions.height)}, layoutDirection = .CLAY_TOP_TO_BOTTOM},
        floating = .{zIndex = 32765, attachPoints = .{element = .CLAY_ATTACH_POINT_LEFT_CENTER, parent = .CLAY_ATTACH_POINT_RIGHT_CENTER}, attachTo = .CLAY_ATTACH_TO_ROOT, clipTo = .CLAY_CLIP_TO_ATTACHED_PARENT},
        border = .{color = CLAY__DEBUGVIEW_COLOR_3, width = .{bottom = 1}}
    }, #code {
        CLAY_AUTO_ID(.{layout = .{sizing = .{CLAY_SIZING_GROW(0), CLAY_SIZING_FIXED(CLAY__DEBUGVIEW_ROW_HEIGHT)}, padding = .{CLAY__DEBUGVIEW_OUTER_PADDING, CLAY__DEBUGVIEW_OUTER_PADDING, 0, 0}, childAlignment = .{y = .CLAY_ALIGN_Y_CENTER}}, backgroundColor = CLAY__DEBUGVIEW_COLOR_2}, #code {
            CLAY_TEXT(CLAY_STRING("Clay Debug Tools"), infoTextConfig);
            CLAY_AUTO_ID(.{layout = .{sizing = {width = CLAY_SIZING_GROW(0)}}}, #code{});
            // Close button
            CLAY_AUTO_ID(.{
                layout = .{sizing = .{CLAY_SIZING_FIXED(CLAY__DEBUGVIEW_ROW_HEIGHT - 10), CLAY_SIZING_FIXED(CLAY__DEBUGVIEW_ROW_HEIGHT - 10)}, childAlignment = .{.CLAY_ALIGN_X_CENTER, .CLAY_ALIGN_Y_CENTER}},
                backgroundColor = .{217, 91, 67, 80},
                cornerRadius = CLAY_CORNER_RADIUS(4),
                border = .{color = .{217, 91, 67, 255}, width = .{1, 1, 1, 1, 0}},
            }, #code {
                Clay_OnHover(HandleDebugViewCloseButtonInteraction, null);
                CLAY_TEXT(CLAY_STRING("x"), CLAY_TEXT_CONFIG(.{textColor = CLAY__DEBUGVIEW_COLOR_4, fontSize = 16}));
            });
        });
        CLAY_AUTO_ID(.{layout = .{sizing = .{CLAY_SIZING_GROW(0), CLAY_SIZING_FIXED(1)}}, backgroundColor = CLAY__DEBUGVIEW_COLOR_3}, #code{});
        CLAY(scrollId, .{layout = .{sizing = .{CLAY_SIZING_GROW(0), CLAY_SIZING_GROW(0)}}, clip = .{horizontal = true, vertical = true, childOffset = Clay_GetScrollOffset()}}, #code {
            CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{sizing = .{CLAY_SIZING_GROW(0), CLAY_SIZING_GROW(0)}, layoutDirection = .CLAY_TOP_TO_BOTTOM}, backgroundColor = ifx ((initialElementsLength + initialRootsLength) & 1) == 0 then CLAY__DEBUGVIEW_COLOR_2 else CLAY__DEBUGVIEW_COLOR_1}, #code {
                panelContentsId := Clay__HashString(CLAY_STRING("Clay__DebugViewPaneOuter"), 0);
                // Element list
                CLAY(panelContentsId, .{layout = .{sizing = .{CLAY_SIZING_GROW(0), CLAY_SIZING_GROW(0)}}, floating = .{zIndex = 32766, pointerCaptureMode = .CLAY_POINTER_CAPTURE_MODE_PASSTHROUGH, attachTo = .CLAY_ATTACH_TO_PARENT, clipTo = .CLAY_CLIP_TO_ATTACHED_PARENT}}, #code {
                    CLAY_AUTO_ID(.{layout = .{sizing = .{CLAY_SIZING_GROW(0), CLAY_SIZING_GROW(0)}, padding = .{CLAY__DEBUGVIEW_OUTER_PADDING, CLAY__DEBUGVIEW_OUTER_PADDING, 0, 0}, layoutDirection = .CLAY_TOP_TO_BOTTOM}}, #code {
                        layoutData = Clay__RenderDebugLayoutElementsList(cast(int32_t)initialRootsLength, highlightedRow);
                    });
                });
                contentWidth :float= Clay__GetHashMapItem(panelContentsId.id).layoutElement.dimensions.width;
                CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{sizing = .{width = CLAY_SIZING_FIXED(contentWidth)}, layoutDirection = .CLAY_TOP_TO_BOTTOM}}, #code {});
                for i : 0..layoutData.rowCount-1 {
                    rowColor :Clay_Color= ifx (i & 1) == 0 then CLAY__DEBUGVIEW_COLOR_2 else CLAY__DEBUGVIEW_COLOR_1;
                    if (i == layoutData.selectedElementRowIndex) {
                        rowColor = CLAY__DEBUGVIEW_COLOR_SELECTED_ROW;
                    }
                    if (i == highlightedRow) {
                        rowColor.r *= 1.25;
                        rowColor.g *= 1.25;
                        rowColor.b *= 1.25;
                    }
                    CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{sizing = .{CLAY_SIZING_GROW(0), CLAY_SIZING_FIXED(CLAY__DEBUGVIEW_ROW_HEIGHT)}, layoutDirection = .CLAY_TOP_TO_BOTTOM}, backgroundColor = rowColor}, #code {});
                }
            });
        });
        CLAY_AUTO_ID(.{layout = .{sizing = .{width = CLAY_SIZING_GROW(0), height = CLAY_SIZING_FIXED(1)}}, backgroundColor = CLAY__DEBUGVIEW_COLOR_3}, #code {});
        selectedItem := Clay__GetHashMapItem(clay_context.debugSelectedElementId);
        if (selectedItem.layoutElement) {
            CLAY_AUTO_ID(.{
                layout = .{sizing = {CLAY_SIZING_GROW(0), CLAY_SIZING_FIXED(300)}, layoutDirection = .CLAY_TOP_TO_BOTTOM},
                backgroundColor = CLAY__DEBUGVIEW_COLOR_2 ,
                clip = .{vertical = true, childOffset = Clay_GetScrollOffset()},
                border = .{color = CLAY__DEBUGVIEW_COLOR_3, width = .{betweenChildren = 1}}
            }, #code {
                CLAY_AUTO_ID(.{layout = .{sizing = .{CLAY_SIZING_GROW(0), CLAY_SIZING_FIXED(CLAY__DEBUGVIEW_ROW_HEIGHT + 8)}, padding = .{CLAY__DEBUGVIEW_OUTER_PADDING, CLAY__DEBUGVIEW_OUTER_PADDING, 0, 0}, childAlignment = {y = .CLAY_ALIGN_Y_CENTER}}}, #code {
                    CLAY_TEXT(CLAY_STRING("Element Configuration"), infoTextConfig);
                    CLAY_AUTO_ID(.{layout = .{sizing = .{width = CLAY_SIZING_GROW(0)}}}, #code {});
                    if (selectedItem.elementId.stringId.length != 0) {
                        CLAY_TEXT(selectedItem.elementId.stringId, infoTitleConfig);
                        if (selectedItem.elementId.offset != 0) {
                            CLAY_TEXT(CLAY_STRING(" ("), infoTitleConfig);
                            CLAY_TEXT(Clay__IntToString(cast(s32)selectedItem.elementId.offset), infoTitleConfig);
                            CLAY_TEXT(CLAY_STRING(")"), infoTitleConfig);
                        }
                    }
                });
                attributeConfigPadding := Clay_Padding.{CLAY__DEBUGVIEW_OUTER_PADDING, CLAY__DEBUGVIEW_OUTER_PADDING, 8, 8};
                // Clay_LayoutConfig debug info
                CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{padding = attributeConfigPadding, childGap = 8, layoutDirection = .CLAY_TOP_TO_BOTTOM}}, #code {
                    CLAY_AUTO_ID(.{layout = .{padding = .{8, 8, 2, 2}}, backgroundColor = .{200, 200, 200, 120}, cornerRadius = CLAY_CORNER_RADIUS(4), border = .{color = .{200, 200, 200, 255}, width = .{1, 1, 1, 1, 0}}}, #code {
                        CLAY_TEXT(CLAY_STRING("Layout"), CLAY_TEXT_CONFIG(.{textColor = CLAY__DEBUGVIEW_COLOR_4, fontSize = 16}));
                    });
                    // .boundingBox
                    CLAY_TEXT(CLAY_STRING("Bounding Box"), infoTitleConfig);
                    CLAY_AUTO_ID(.{layout = .{layoutDirection = .CLAY_LEFT_TO_RIGHT}}, #code {
                        CLAY_TEXT(CLAY_STRING("{ x: "), infoTextConfig);
                        CLAY_TEXT(Clay__IntToString(cast(s32)selectedItem.boundingBox.x), infoTextConfig);
                        CLAY_TEXT(CLAY_STRING(", y: "), infoTextConfig);
                        CLAY_TEXT(Clay__IntToString(cast(s32)selectedItem.boundingBox.y), infoTextConfig);
                        CLAY_TEXT(CLAY_STRING(", width: "), infoTextConfig);
                        CLAY_TEXT(Clay__IntToString(cast(s32)selectedItem.boundingBox.width), infoTextConfig);
                        CLAY_TEXT(CLAY_STRING(", height: "), infoTextConfig);
                        CLAY_TEXT(Clay__IntToString(cast(s32)selectedItem.boundingBox.height), infoTextConfig);
                        CLAY_TEXT(CLAY_STRING(" }"), infoTextConfig);
                    });
                    if (!selectedItem.layoutElement.isTextElement) {
                        // .layoutDirection
                        CLAY_TEXT(CLAY_STRING("Layout Direction"), infoTitleConfig);
                        layoutConfig := *selectedItem.layoutElement.config.layout;
                        CLAY_TEXT(ifx layoutConfig.layoutDirection == .CLAY_TOP_TO_BOTTOM then CLAY_STRING("TOP_TO_BOTTOM") else CLAY_STRING("LEFT_TO_RIGHT"), infoTextConfig);
                        // .sizing
                        CLAY_TEXT(CLAY_STRING("Sizing"), infoTitleConfig);
                        CLAY_AUTO_ID(.{layout = .{layoutDirection = .CLAY_LEFT_TO_RIGHT}}, #code {
                            CLAY_TEXT(CLAY_STRING("width: "), infoTextConfig);
                            Clay__RenderDebugLayoutSizing(layoutConfig.sizing.width, infoTextConfig);
                        });
                        CLAY_AUTO_ID(.{layout = .{layoutDirection = .CLAY_LEFT_TO_RIGHT}}, #code {
                            CLAY_TEXT(CLAY_STRING("height: "), infoTextConfig);
                            Clay__RenderDebugLayoutSizing(layoutConfig.sizing.height, infoTextConfig);
                        });
                        // .padding
                        CLAY_TEXT(CLAY_STRING("Padding"), infoTitleConfig);
                        CLAY(CLAY_ID("Clay__DebugViewElementInfoPadding"), .{}, #code {
                            CLAY_TEXT(CLAY_STRING("{ left: "), infoTextConfig);
                            CLAY_TEXT(Clay__IntToString(layoutConfig.padding.left), infoTextConfig);
                            CLAY_TEXT(CLAY_STRING(", right: "), infoTextConfig);
                            CLAY_TEXT(Clay__IntToString(layoutConfig.padding.right), infoTextConfig);
                            CLAY_TEXT(CLAY_STRING(", top: "), infoTextConfig);
                            CLAY_TEXT(Clay__IntToString(layoutConfig.padding.top), infoTextConfig);
                            CLAY_TEXT(CLAY_STRING(", bottom: "), infoTextConfig);
                            CLAY_TEXT(Clay__IntToString(layoutConfig.padding.bottom), infoTextConfig);
                            CLAY_TEXT(CLAY_STRING(" }"), infoTextConfig);
                        });
                        // .childGap
                        CLAY_TEXT(CLAY_STRING("Child Gap"), infoTitleConfig);
                        CLAY_TEXT(Clay__IntToString(layoutConfig.childGap), infoTextConfig);
                        // .childAlignment
                        CLAY_TEXT(CLAY_STRING("Child Alignment"), infoTitleConfig);
                        CLAY_AUTO_ID(.{layout = .{layoutDirection = .CLAY_LEFT_TO_RIGHT}}, #code {
                            CLAY_TEXT(CLAY_STRING("{ x: "), infoTextConfig);
                            alignX := CLAY_STRING("LEFT");
                            if (layoutConfig.childAlignment.x == .CLAY_ALIGN_X_CENTER) {
                                alignX = CLAY_STRING("CENTER");
                            } else if (layoutConfig.childAlignment.x == .CLAY_ALIGN_X_RIGHT) {
                                alignX = CLAY_STRING("RIGHT");
                            }
                            CLAY_TEXT(alignX, infoTextConfig);
                            CLAY_TEXT(CLAY_STRING(", y: "), infoTextConfig);
                            alignY := CLAY_STRING("TOP");
                            if (layoutConfig.childAlignment.y == .CLAY_ALIGN_Y_CENTER) {
                                alignY = CLAY_STRING("CENTER");
                            } else if (layoutConfig.childAlignment.y == .CLAY_ALIGN_Y_BOTTOM) {
                                alignY = CLAY_STRING("BOTTOM");
                            }
                            CLAY_TEXT(alignY, infoTextConfig);
                            CLAY_TEXT(CLAY_STRING(" }"), infoTextConfig);
                        });
                    }
                });
                if (selectedItem.layoutElement.isTextElement) {
                    textConfig := *selectedItem.layoutElement.textConfig;
                    CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{padding = attributeConfigPadding, childGap = 8, layoutDirection = .CLAY_TOP_TO_BOTTOM}}, #code {
                        Clay__DebugViewRenderElementConfigHeader(selectedItem.elementId.stringId, .CLAY__ELEMENT_CONFIG_TYPE_TEXT);
                        // .fontSize
                        CLAY_TEXT(CLAY_STRING("Font Size"), infoTitleConfig);
                        CLAY_TEXT(Clay__IntToString(textConfig.fontSize), infoTextConfig);
                        // .fontId
                        CLAY_TEXT(CLAY_STRING("Font ID"), infoTitleConfig);
                        CLAY_TEXT(Clay__IntToString(textConfig.fontId), infoTextConfig);
                        // .lineHeight
                        CLAY_TEXT(CLAY_STRING("Line Height"), infoTitleConfig);
                        CLAY_TEXT(ifx textConfig.lineHeight == 0 then CLAY_STRING("auto") else Clay__IntToString(textConfig.lineHeight), infoTextConfig);
                        // .letterSpacing
                        CLAY_TEXT(CLAY_STRING("Letter Spacing"), infoTitleConfig);
                        CLAY_TEXT(Clay__IntToString(textConfig.letterSpacing), infoTextConfig);
                        // .wrapMode
                        CLAY_TEXT(CLAY_STRING("Wrap Mode"), infoTitleConfig);
                        wrapMode := CLAY_STRING("WORDS");
                        if (textConfig.wrapMode == .CLAY_TEXT_WRAP_NONE) {
                            wrapMode = CLAY_STRING("NONE");
                        } else if (textConfig.wrapMode == .CLAY_TEXT_WRAP_NEWLINES) {
                            wrapMode = CLAY_STRING("NEWLINES");
                        }
                        CLAY_TEXT(wrapMode, infoTextConfig);
                        // .textAlignment
                        CLAY_TEXT(CLAY_STRING("Text Alignment"), infoTitleConfig);
                        textAlignment := CLAY_STRING("LEFT");
                        if (textConfig.textAlignment == .CLAY_TEXT_ALIGN_CENTER) {
                            textAlignment = CLAY_STRING("CENTER");
                        } else if (textConfig.textAlignment == .CLAY_TEXT_ALIGN_RIGHT) {
                            textAlignment = CLAY_STRING("RIGHT");
                        }
                        CLAY_TEXT(textAlignment, infoTextConfig);
                        // .textColor
                        CLAY_TEXT(CLAY_STRING("Text Color"), infoTitleConfig);
                        Clay__RenderDebugViewColor(textConfig.textColor, infoTextConfig);
                    });
                } else {
                    CLAY(CLAY_ID("Clay__DebugViewElementInfoSharedBody"), Clay_ElementDeclaration.{layout = .{padding = attributeConfigPadding, childGap = 8, layoutDirection = .CLAY_TOP_TO_BOTTOM}}, #code {
                        labelConfig := Clay__DebugGetElementConfigTypeLabel(.CLAY__ELEMENT_CONFIG_TYPE_BACKGROUND_COLOR);
                        backgroundColor := labelConfig.color;
                        backgroundColor.a = 90;
                        CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{padding = .{8, 8, 2, 2}}, backgroundColor = backgroundColor, cornerRadius = CLAY_CORNER_RADIUS(4), border = .{color = labelConfig.color, width = .{1, 1, 1, 1, 0}}}, #code {
                            CLAY_TEXT(CLAY_STRING("Color & Radius"), CLAY_TEXT_CONFIG(.{textColor = CLAY__DEBUGVIEW_COLOR_4, fontSize = 16}));
                        });
                        // .backgroundColor
                        if (selectedItem.layoutElement.config.backgroundColor.a > 0) {
                            CLAY_TEXT(CLAY_STRING("Background Color"), infoTitleConfig);
                            Clay__RenderDebugViewColor(selectedItem.layoutElement.config.backgroundColor, infoTextConfig);
                        }
                        // .cornerRadius
                        if (!Clay__MemCmp(cast(*u8)*selectedItem.layoutElement.config.cornerRadius, cast(*u8)DEFAULT_PTR(Clay_CornerRadius), size_of(Clay_CornerRadius))) {
                            CLAY_TEXT(CLAY_STRING("Corner Radius"), infoTitleConfig);
                            Clay__RenderDebugViewCornerRadius(selectedItem.layoutElement.config.cornerRadius, infoTextConfig);
                        }
                        // .overlayColor
                        if (selectedItem.layoutElement.config.overlayColor.a > 0) {
                            CLAY_TEXT(CLAY_STRING("Overlay Color"), infoTitleConfig);
                            Clay__RenderDebugViewColor(selectedItem.layoutElement.config.overlayColor, infoTextConfig);
                        }
                    });
                    if (selectedItem.layoutElement.config.aspectRatio.aspectRatio > 0) {
                        aspectRatioConfig := *selectedItem.layoutElement.config.aspectRatio;
                        CLAY(CLAY_ID("Clay__DebugViewElementInfoAspectRatioBody"), Clay_ElementDeclaration.{layout = .{padding = attributeConfigPadding, childGap = 8, layoutDirection = .CLAY_TOP_TO_BOTTOM}}, #code {
                            Clay__DebugViewRenderElementConfigHeader(selectedItem.elementId.stringId, .CLAY__ELEMENT_CONFIG_TYPE_ASPECT);
                            CLAY_TEXT(CLAY_STRING("Aspect Ratio"), infoTitleConfig);
                            // Aspect Ratio
                            CLAY(CLAY_ID("Clay__DebugViewElementInfoAspectRatio"), .{}, #code {
                                CLAY_TEXT(Clay__IntToString(cast(s32)aspectRatioConfig.aspectRatio), infoTextConfig);
                                CLAY_TEXT(CLAY_STRING("."), infoTextConfig);
                                frac :float= aspectRatioConfig.aspectRatio - cast(s32)(aspectRatioConfig.aspectRatio);
                                frac *= 100;
                                if (cast(s32)frac < 10) {
                                    CLAY_TEXT(CLAY_STRING("0"), infoTextConfig);
                                }
                                CLAY_TEXT(Clay__IntToString(cast(s32)frac), infoTextConfig);
                            });
                        });
                    }
                    if (selectedItem.layoutElement.config.image.imageData) {
                        imageConfig := *selectedItem.layoutElement.config.image;
                        aspectConfig := Clay_AspectRatioElementConfig.{1};
                        if (selectedItem.layoutElement.config.aspectRatio.aspectRatio > 0) {
                            aspectConfig = selectedItem.layoutElement.config.aspectRatio;
                        }
                        CLAY(CLAY_ID("Clay__DebugViewElementInfoImageBody"), Clay_ElementDeclaration.{layout = .{padding = attributeConfigPadding, childGap = 8, layoutDirection = .CLAY_TOP_TO_BOTTOM}}, #code {
                            Clay__DebugViewRenderElementConfigHeader(selectedItem.elementId.stringId, .CLAY__ELEMENT_CONFIG_TYPE_IMAGE);
                            // Image Preview
                            CLAY_TEXT(CLAY_STRING("Preview"), infoTitleConfig);
                            CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{sizing = .{width = CLAY_SIZING_GROW(64, 128), height = CLAY_SIZING_GROW(64, 128)}}, aspectRatio = aspectConfig, image = imageConfig.*}, #code {});
                        });
                    }
                    if (selectedItem.layoutElement.config.floating.attachTo != .CLAY_ATTACH_TO_NONE) {
                        floatingConfig := *selectedItem.layoutElement.config.floating;
                        CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{padding = attributeConfigPadding, childGap = 8, layoutDirection = .CLAY_TOP_TO_BOTTOM}}, #code {
                            Clay__DebugViewRenderElementConfigHeader(selectedItem.elementId.stringId, .CLAY__ELEMENT_CONFIG_TYPE_FLOATING);
                            // .offset
                            CLAY_TEXT(CLAY_STRING("Offset"), infoTitleConfig);
                            CLAY_AUTO_ID(.{layout = .{layoutDirection = .CLAY_LEFT_TO_RIGHT}}, #code {
                                CLAY_TEXT(CLAY_STRING("{ x: "), infoTextConfig);
                                CLAY_TEXT(Clay__IntToString(cast(s32)floatingConfig.offset.x), infoTextConfig);
                                CLAY_TEXT(CLAY_STRING(", y: "), infoTextConfig);
                                CLAY_TEXT(Clay__IntToString(cast(s32)floatingConfig.offset.y), infoTextConfig);
                                CLAY_TEXT(CLAY_STRING(" }"), infoTextConfig);
                            });
                            // .expand
                            CLAY_TEXT(CLAY_STRING("Expand"), infoTitleConfig);
                            CLAY_AUTO_ID(.{layout = .{layoutDirection = .CLAY_LEFT_TO_RIGHT}}, #code {
                                CLAY_TEXT(CLAY_STRING("{ width: "), infoTextConfig);
                                CLAY_TEXT(Clay__IntToString(cast(s32)floatingConfig.expand.width), infoTextConfig);
                                CLAY_TEXT(CLAY_STRING(", height: "), infoTextConfig);
                                CLAY_TEXT(Clay__IntToString(cast(s32)floatingConfig.expand.height), infoTextConfig);
                                CLAY_TEXT(CLAY_STRING(" }"), infoTextConfig);
                            });
                            // .zIndex
                            CLAY_TEXT(CLAY_STRING("z-index"), infoTitleConfig);
                            CLAY_TEXT(Clay__IntToString(floatingConfig.zIndex), infoTextConfig);
                            // .parentId
                            CLAY_TEXT(CLAY_STRING("Parent"), infoTitleConfig);
                            hashItem := Clay__GetHashMapItem(floatingConfig.parentId);
                            CLAY_TEXT(hashItem.elementId.stringId, infoTextConfig);
                            // .attachPoints
                            CLAY_TEXT(CLAY_STRING("Attach Points"), infoTitleConfig);
                            CLAY_AUTO_ID(.{layout = .{layoutDirection = .CLAY_LEFT_TO_RIGHT}}, #code {
                                CLAY_TEXT(CLAY_STRING("{ element: "), infoTextConfig);
                                attachPointElement := CLAY_STRING("LEFT_TOP");
                                if (floatingConfig.attachPoints.element == .CLAY_ATTACH_POINT_LEFT_CENTER) {
                                    attachPointElement = CLAY_STRING("LEFT_CENTER");
                                } else if (floatingConfig.attachPoints.element == .CLAY_ATTACH_POINT_LEFT_BOTTOM) {
                                    attachPointElement = CLAY_STRING("LEFT_BOTTOM");
                                } else if (floatingConfig.attachPoints.element == .CLAY_ATTACH_POINT_CENTER_TOP) {
                                    attachPointElement = CLAY_STRING("CENTER_TOP");
                                } else if (floatingConfig.attachPoints.element == .CLAY_ATTACH_POINT_CENTER_CENTER) {
                                    attachPointElement = CLAY_STRING("CENTER_CENTER");
                                } else if (floatingConfig.attachPoints.element == .CLAY_ATTACH_POINT_CENTER_BOTTOM) {
                                    attachPointElement = CLAY_STRING("CENTER_BOTTOM");
                                } else if (floatingConfig.attachPoints.element == .CLAY_ATTACH_POINT_RIGHT_TOP) {
                                    attachPointElement = CLAY_STRING("RIGHT_TOP");
                                } else if (floatingConfig.attachPoints.element == .CLAY_ATTACH_POINT_RIGHT_CENTER) {
                                    attachPointElement = CLAY_STRING("RIGHT_CENTER");
                                } else if (floatingConfig.attachPoints.element == .CLAY_ATTACH_POINT_RIGHT_BOTTOM) {
                                    attachPointElement = CLAY_STRING("RIGHT_BOTTOM");
                                }
                                CLAY_TEXT(attachPointElement, infoTextConfig);
                                attachPointParent := CLAY_STRING("LEFT_TOP");
                                if (floatingConfig.attachPoints.parent == .CLAY_ATTACH_POINT_LEFT_CENTER) {
                                    attachPointParent = CLAY_STRING("LEFT_CENTER");
                                } else if (floatingConfig.attachPoints.parent == .CLAY_ATTACH_POINT_LEFT_BOTTOM) {
                                    attachPointParent = CLAY_STRING("LEFT_BOTTOM");
                                } else if (floatingConfig.attachPoints.parent == .CLAY_ATTACH_POINT_CENTER_TOP) {
                                    attachPointParent = CLAY_STRING("CENTER_TOP");
                                } else if (floatingConfig.attachPoints.parent == .CLAY_ATTACH_POINT_CENTER_CENTER) {
                                    attachPointParent = CLAY_STRING("CENTER_CENTER");
                                } else if (floatingConfig.attachPoints.parent == .CLAY_ATTACH_POINT_CENTER_BOTTOM) {
                                    attachPointParent = CLAY_STRING("CENTER_BOTTOM");
                                } else if (floatingConfig.attachPoints.parent == .CLAY_ATTACH_POINT_RIGHT_TOP) {
                                    attachPointParent = CLAY_STRING("RIGHT_TOP");
                                } else if (floatingConfig.attachPoints.parent == .CLAY_ATTACH_POINT_RIGHT_CENTER) {
                                    attachPointParent = CLAY_STRING("RIGHT_CENTER");
                                } else if (floatingConfig.attachPoints.parent == .CLAY_ATTACH_POINT_RIGHT_BOTTOM) {
                                    attachPointParent = CLAY_STRING("RIGHT_BOTTOM");
                                }
                                CLAY_TEXT(CLAY_STRING(", parent: "), infoTextConfig);
                                CLAY_TEXT(attachPointParent, infoTextConfig);
                                CLAY_TEXT(CLAY_STRING(" }"), infoTextConfig);
                            });
                            // .pointerCaptureMode
                            CLAY_TEXT(CLAY_STRING("Pointer Capture Mode"), infoTitleConfig);
                            pointerCaptureMode := CLAY_STRING("NONE");
                            if (floatingConfig.pointerCaptureMode == .CLAY_POINTER_CAPTURE_MODE_PASSTHROUGH) {
                                pointerCaptureMode = CLAY_STRING("PASSTHROUGH");
                            }
                            CLAY_TEXT(pointerCaptureMode, infoTextConfig);
                            // .attachTo
                            CLAY_TEXT(CLAY_STRING("Attach To"), infoTitleConfig);
                            attachTo := CLAY_STRING("NONE");
                            if (floatingConfig.attachTo == .CLAY_ATTACH_TO_PARENT) {
                                attachTo = CLAY_STRING("PARENT");
                            } else if (floatingConfig.attachTo == .CLAY_ATTACH_TO_ELEMENT_WITH_ID) {
                                attachTo = CLAY_STRING("ELEMENT_WITH_ID");
                            } else if (floatingConfig.attachTo == .CLAY_ATTACH_TO_ROOT) {
                                attachTo = CLAY_STRING("ROOT");
                            }
                            CLAY_TEXT(attachTo, infoTextConfig);
                            // .clipTo
                            CLAY_TEXT(CLAY_STRING("Clip To"), infoTitleConfig);
                            clipTo := CLAY_STRING("ATTACHED_PARENT");
                            if (floatingConfig.clipTo == .CLAY_CLIP_TO_NONE) {
                                clipTo = CLAY_STRING("NONE");
                            }
                            CLAY_TEXT(clipTo, infoTextConfig);
                        });
                    }
                    clipConfig := *selectedItem.layoutElement.config.clip;
                    if (clipConfig.horizontal || clipConfig.vertical) {
                        CLAY_AUTO_ID(Clay_ElementDeclaration.{layout = .{padding = attributeConfigPadding, childGap = 8, layoutDirection = .CLAY_TOP_TO_BOTTOM}}, #code {
                            Clay__DebugViewRenderElementConfigHeader(selectedItem.elementId.stringId, .CLAY__ELEMENT_CONFIG_TYPE_CLIP);
                            // .vertical
                            CLAY_TEXT(CLAY_STRING("Vertical"), infoTitleConfig);
                            CLAY_TEXT(ifx clipConfig.vertical then CLAY_STRING("true") else CLAY_STRING("false"), infoTextConfig);
                            // .horizontal
                            CLAY_TEXT(CLAY_STRING("Horizontal"), infoTitleConfig);
                            CLAY_TEXT(ifx clipConfig.horizontal then CLAY_STRING("true") else CLAY_STRING("false"), infoTextConfig);
                        });
                    }
                    borderConfig := *selectedItem.layoutElement.config.border;
                    if (Clay__BorderHasAnyWidth(borderConfig)) {
                        CLAY(CLAY_ID("Clay__DebugViewElementInfoBorderBody"), Clay_ElementDeclaration.{layout = .{padding = attributeConfigPadding, childGap = 8, layoutDirection = .CLAY_TOP_TO_BOTTOM}}, #code {
                            Clay__DebugViewRenderElementConfigHeader(selectedItem.elementId.stringId, .CLAY__ELEMENT_CONFIG_TYPE_BORDER);
                            CLAY_TEXT(CLAY_STRING("Border Widths"), infoTitleConfig);
                            CLAY_AUTO_ID(.{layout = .{layoutDirection = .CLAY_LEFT_TO_RIGHT}}, #code {
                                CLAY_TEXT(CLAY_STRING("{ left: "), infoTextConfig);
                                CLAY_TEXT(Clay__IntToString(borderConfig.width.left), infoTextConfig);
                                CLAY_TEXT(CLAY_STRING(", right: "), infoTextConfig);
                                CLAY_TEXT(Clay__IntToString(borderConfig.width.right), infoTextConfig);
                                CLAY_TEXT(CLAY_STRING(", top: "), infoTextConfig);
                                CLAY_TEXT(Clay__IntToString(borderConfig.width.top), infoTextConfig);
                                CLAY_TEXT(CLAY_STRING(", bottom: "), infoTextConfig);
                                CLAY_TEXT(Clay__IntToString(borderConfig.width.bottom), infoTextConfig);
                                CLAY_TEXT(CLAY_STRING(" }"), infoTextConfig);
                            });
                            // .textColor
                            CLAY_TEXT(CLAY_STRING("Border Color"), infoTitleConfig);
                            Clay__RenderDebugViewColor(borderConfig.color, infoTextConfig);
                        });
                    }
                }
            });
        } else {
            CLAY(CLAY_ID("Clay__DebugViewWarningsScrollPane"), .{layout = .{sizing = .{CLAY_SIZING_GROW(0), CLAY_SIZING_FIXED(300)}, childGap = 6, layoutDirection = .CLAY_TOP_TO_BOTTOM}, backgroundColor = CLAY__DEBUGVIEW_COLOR_2, clip = .{horizontal = true, vertical = true, childOffset = Clay_GetScrollOffset()}}, #code {
                warningConfig := CLAY_TEXT_CONFIG(.{textColor = CLAY__DEBUGVIEW_COLOR_4, fontSize = 16, wrapMode = .CLAY_TEXT_WRAP_NONE});
                CLAY(CLAY_ID("Clay__DebugViewWarningItemHeader"), .{layout = .{sizing = .{height = CLAY_SIZING_FIXED(CLAY__DEBUGVIEW_ROW_HEIGHT)}, padding = .{CLAY__DEBUGVIEW_OUTER_PADDING, CLAY__DEBUGVIEW_OUTER_PADDING, 0, 0}, childGap = 8, childAlignment = .{y = .CLAY_ALIGN_Y_CENTER}}}, #code {
                    CLAY_TEXT(CLAY_STRING("Warnings"), warningConfig);
                });
                CLAY(CLAY_ID("Clay__DebugViewWarningsTopBorder"), .{layout = .{sizing = .{width = CLAY_SIZING_GROW(0), height = CLAY_SIZING_FIXED(1)}}, backgroundColor = .{200, 200, 200, 255}}, #code {});
                previousWarningsLength :s32= clay_context.warnings.length;
                for i : 0..previousWarningsLength-1 {
                    warning := clay_context.warnings.internalArray[i];
                    CLAY(CLAY_IDI("Clay__DebugViewWarningItem", cast(u32)i), .{layout = .{sizing = .{height = CLAY_SIZING_FIXED(CLAY__DEBUGVIEW_ROW_HEIGHT)}, padding = .{CLAY__DEBUGVIEW_OUTER_PADDING, CLAY__DEBUGVIEW_OUTER_PADDING, 0, 0}, childGap = 8, childAlignment = .{y = .CLAY_ALIGN_Y_CENTER}}}, #code {
                        CLAY_TEXT(warning.baseMessage, warningConfig);
                        if (warning.dynamicMessage.length > 0) {
                            CLAY_TEXT(warning.dynamicMessage, warningConfig);
                        }
                    });
                }
            });
        }
    });
}

// Clay__CloneElementsWithExitTransition :: () -> void #foreign libclay;
Clay__CloneElementsWithExitTransition :: () {
    clay_context := Clay_GetCurrentContext();
    nextIndex :int32_t= clay_context.layoutElements.capacity - 1;
    nextChildIndex :int32_t= clay_context.layoutElementChildren.capacity - 1;

    for i : 0..clay_context.transitionDatas.length-1 {
        // print("%, %\n", i, clay_context.transitionDatas.length);
        data := Array_Get(*clay_context.transitionDatas, i);
        config := *data.elementThisFrame.config.transition;
        if (data.transitionOut) {
            bfsBuffer := clay_context.openLayoutElementStack;
            bfsBuffer.length = 0;
            newElement := Array_Set_DontTouchLength(*clay_context.layoutElements, nextIndex, data.elementThisFrame.*);
            Array_Set_DontTouchLength(*clay_context.layoutElementIdStrings, nextIndex, Array_GetCheckCapacity(*clay_context.layoutElementIdStrings, xx(data.elementThisFrame - clay_context.layoutElements.internalArray)).*);
            Array_Add(*bfsBuffer, nextIndex);
            data.elementThisFrame = newElement;
            nextIndex -= 1;

            bufferIndex :s32= 0;
            while(bufferIndex < bfsBuffer.length) {
                layoutElement := Array_GetCheckCapacity(*clay_context.layoutElements, Array_GetValue(*bfsBuffer, bufferIndex));
                bufferIndex += 1;
                for < j : 0..cast(int)layoutElement.children.length-1 {
                    childElement := Array_GetCheckCapacity(*clay_context.layoutElements, layoutElement.children.elements[j]);
                    Array_Add(*bfsBuffer, nextIndex);
                    newChildElement := Array_Set_DontTouchLength(*clay_context.layoutElements, nextIndex, childElement.*);
                    Array_Set_DontTouchLength(*clay_context.layoutElementIdStrings, nextIndex, Array_GetCheckCapacity(*clay_context.layoutElementIdStrings, xx(childElement - clay_context.layoutElements.internalArray)).*);
                    Array_Set_DontTouchLength(*clay_context.layoutElementChildren, nextChildIndex, nextIndex);
                    nextIndex -= 1;
                    nextChildIndex -= 1;
                }
                layoutElement.children.elements = *clay_context.layoutElementChildren.internalArray[nextChildIndex + 1];
            }
        }
    }
};

// Clay_EndLayout :: (deltaTime : float) -> Clay_RenderCommandArray #foreign libclay;
Clay_EndLayout :: (deltaTime : float) -> Clay_RenderCommandArray {
    clay_context := Clay_GetCurrentContext();
    Clay__CloseElement();

    if (clay_context.openLayoutElementStack.length > 1) {
        clay_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
            errorType = .CLAY_ERROR_TYPE_UNBALANCED_OPEN_CLOSE,
            errorText = CLAY_STRING("There were still open layout elements when EndLayout was called. This results from an unequal number of calls to Clay__OpenElement and Clay__CloseElement."),
            userData = clay_context.errorHandler.userData
        });
    }

    // Prune non exiting transitions
    for i : 0..clay_context.transitionDatas.length-1 {
        data := Array_Get(*clay_context.transitionDatas, i);
        hashMapItem := Clay__GetHashMapItem(data.elementId);
        // Transition element exited and doesn't have an exit handler defined
        // Or, the user deleted the transition handler from one frame to the next
        if (!data.transitionOut && (hashMapItem.generation <= clay_context.generation || !hashMapItem.layoutElement.config.transition.handler)) {
            Array_RemoveSwapback(*clay_context.transitionDatas, i);
            i -= 1;
            continue;
        }
    }

    elementIdsToRemoveTransitions := clay_context.reusableElementIndexBuffer;
    elementIdsToRemoveTransitions.length = 0;

    for i : 0..clay_context.transitionDatas.length-1 {
        data := Array_Get(*clay_context.transitionDatas, i);
        hashMapItem := Clay__GetHashMapItem(data.elementId);
        // This might seems strange - can't we just look up the element itself, and check the config to see whether it has an exit transition defined?
        // That would work fine if the element actually had an exit transition in the first place. If it doesn't have an exit transition defined, the element
        // will have simply disappeared completely at this point, and there will be no element through which to access the config.
        if (data.transitionOut) {
            config := *data.elementThisFrame.config.transition;
            // Element wasn't found this frame - either delete transition data or transition out
            if (hashMapItem.generation <= clay_context.generation) {
                parentHashMapItem := Clay__GetHashMapItem(data.parentId);
                // Don't exit transition if the parent has also exited and SKIP_WHEN_PARENT_EXITS is used
                if (config.exit.trigger == .CLAY_TRANSITION_EXIT_TRIGGER_WHEN_PARENT_EXITS || !parentHashMapItem || parentHashMapItem.generation > clay_context.generation) {
                    // This if only runs one single time when the element first starts exiting
                    if (data.state != .CLAY_TRANSITION_STATE_EXITING) {
                        if (parentHashMapItem.generation <= clay_context.generation) {
                            data.elementThisFrame.config.floating.attachTo = .CLAY_ATTACH_TO_ROOT;
                            data.elementThisFrame.config.floating.offset = Clay_Vector2.{ hashMapItem.boundingBox.x, hashMapItem.boundingBox.y };
                            data.elementThisFrame.config.floating.parentId = Clay__HashString(CLAY_STRING("Clay__RootContainer"), 0).id;
                        }
                        hashMapItem.appearedThisFrame = false;
                        data.elementThisFrame.exiting = true;
                        data.elementThisFrame.config.layout.sizing.width = CLAY_SIZING_FIXED(data.elementThisFrame.dimensions.width);
                        data.elementThisFrame.config.layout.sizing.height = CLAY_SIZING_FIXED(data.elementThisFrame.dimensions.height);
                        data.state = .CLAY_TRANSITION_STATE_EXITING;
                        data.activeProperties = config.properties;
                        data.elapsedTime = 0;
                        data.targetState = config.exit.setFinalState(data.targetState, config.properties);
                    }

                    // Below this line runs every frame while element is exiting -----------

                    // Clone the entire subtree back into the main UI layout tree
                    bfsBuffer := clay_context.openLayoutElementStack;
                    bfsBuffer.length = 0;
                    data.elementThisFrame = Array_Add(*clay_context.layoutElements, data.elementThisFrame.*);
                    exitingElementIndex :int32_t= xx(data.elementThisFrame - clay_context.layoutElements.internalArray);
                    Array_Add(*clay_context.layoutElementIdStrings, Array_GetCheckCapacity(*clay_context.layoutElementIdStrings, exitingElementIndex).*);
                    Array_Add(*clay_context.layoutElementClipElementIds, Array_GetCheckCapacity(*clay_context.layoutElementClipElementIds, exitingElementIndex).*);
                    Array_Add(*bfsBuffer, exitingElementIndex);
                    bufferIndex :int32_t= 0;
                    while (bufferIndex < bfsBuffer.length) {
                        layoutElement := Array_GetCheckCapacity(*clay_context.layoutElements, Array_GetValue(*bfsBuffer, bufferIndex));
                        bfsMapItem := Clay__GetHashMapItem(layoutElement.id);
                        // Children of exiting elements may have been moved elsewhere in the layout, this prevents a duplicate ID error if they still exist.
                        if (bfsMapItem.generation <= clay_context.generation) {
                            //                                      V suspicious
                            Clay__AddHashMapItem(Clay_ElementId.{id = layoutElement.id}, layoutElement);
                            firstChildSlot := clay_context.layoutElementChildren.length;
                            newChildrenLength := layoutElement.children.length;
                            for j : 0..cast(int)layoutElement.children.length-1 {
                                // print("j = %, len = %\n", j, layoutElement.children.length);
                                childElement := Array_GetCheckCapacity(*clay_context.layoutElements, layoutElement.children.elements[j]);
                                childMapItem := Clay__GetHashMapItem(childElement.id);
                                if (childMapItem.generation <= clay_context.generation) {
                                    // Remove any nested transitions inside exiting trees
                                    if (!childElement.isTextElement && childElement.config.transition.handler) {
                                        Array_Add(*elementIdsToRemoveTransitions, cast(s32)childElement.id);
                                    }
                                    childElementIndex := childElement - clay_context.layoutElements.internalArray;
                                    newChildElement := Array_Add(*clay_context.layoutElements, childElement.*);
                                    Array_Add(*clay_context.layoutElementIdStrings, Array_GetCheckCapacity(*clay_context.layoutElementIdStrings, cast(s32)childElementIndex).*);
                                    Array_Add(*clay_context.layoutElementClipElementIds, Array_GetCheckCapacity(*clay_context.layoutElementClipElementIds, cast(s32)childElementIndex).*);
                                    Array_Add(*bfsBuffer, clay_context.layoutElements.length - 1);
                                    if (newChildElement.isTextElement) {
                                        newChildElement.textElementData.wrappedLines.length = 0;
                                    }
                                    Array_Add(*clay_context.layoutElementChildren, clay_context.layoutElements.length - 1);
                                } else {
                                    newChildrenLength -= 1;
                                }
                            }
                            layoutElement.children = Clay__LayoutElementChildren.{
                                elements = *clay_context.layoutElementChildren.internalArray[firstChildSlot],
                                length = newChildrenLength,
                            };
                        }
                        bufferIndex += 1;
                    }
                    hashMapItem.layoutElement = data.elementThisFrame;

                    // Reattach the inserted subtree to its previous parent if it still exists
                    // and the exiting element is not floating
                    floatingConfig := *hashMapItem.layoutElement.config.floating;
                    if (parentHashMapItem.generation > clay_context.generation && floatingConfig.attachTo == .CLAY_ATTACH_TO_NONE) {
                        parentElement := parentHashMapItem.layoutElement;
                        newChildrenStartIndex := clay_context.layoutElementChildren.length;
                        found := false;
                        if (config.exit.siblingOrdering == .CLAY_EXIT_TRANSITION_ORDERING_UNDERNEATH_SIBLINGS) {
                            Array_Add(*clay_context.layoutElementChildren, exitingElementIndex);
                            found = true;
                        }
                        for j : 0..parentElement.children.length-1 {
                            if (config.exit.siblingOrdering == .CLAY_EXIT_TRANSITION_ORDERING_NATURAL_ORDER && j == data.siblingIndex) {
                                Array_Add(*clay_context.layoutElementChildren, exitingElementIndex);
                                found = true;
                            }
                            Array_Add(*clay_context.layoutElementChildren, parentElement.children.elements[j]);
                        }
                        if (!found) {
                            Array_Add(*clay_context.layoutElementChildren, exitingElementIndex);
                        }
                        parentElement.children.length += 1;
                        parentElement.children.elements = *clay_context.layoutElementChildren.internalArray[newChildrenStartIndex];
                    // Otherwise, create the tree root for the floating element (needs to be created every frame)
                    } else {
                        Array_Add(*clay_context.layoutElementTreeRoots, Clay__LayoutElementTreeRoot.{
                            layoutElementIndex = cast(int32_t)(data.elementThisFrame - clay_context.layoutElements.internalArray),
                            parentId = floatingConfig.parentId,
                            zIndex = floatingConfig.zIndex,
                        });
                    }
                // Parent exited, just delete child without exit transition
                } else {
                    Array_RemoveSwapback(*clay_context.transitionDatas, i);
                    i -= 1;
                    continue;
                }
            }
        }
    }

    for i : 0..elementIdsToRemoveTransitions.length-1 {
        for j : 0..clay_context.transitionDatas.length-1 {
            if (Array_Get(*clay_context.transitionDatas, j).elementId == cast(u32)Array_GetValue(*elementIdsToRemoveTransitions, i)) {
                Array_RemoveSwapback(*clay_context.transitionDatas, j);
                break;
            }
        }
    }

    if (clay_context.booleanWarnings.maxElementsExceeded) {
        message :Clay_String= CLAY_STRING("Clay Error: Layout elements exceeded Clay__maxElementCount");
        Clay__AddRenderCommand(Clay_RenderCommand.{
            boundingBox = .{clay_context.layoutDimensions.width / 2 - 59 * 4, clay_context.layoutDimensions.height / 2, 0, 0 },
            renderData = .{text = .{stringContents = Clay_StringSlice.{length = message.length, chars = message.chars, baseChars = message.chars}, textColor = .{255, 0, 0, 255}, fontSize = 16}},
            commandType = .CLAY_RENDER_COMMAND_TYPE_TEXT
        });
    } else {
        if (clay_context.transitionDatas.length > 0) {
            Clay__CalculateFinalLayout(deltaTime, false, false);

            {
                i := 0;
                while i < clay_context.transitionDatas.length {
                    defer i += 1;
                    transitionData := Array_Get(*clay_context.transitionDatas, xx i);
                    currentElement := transitionData.elementThisFrame;
                    mapItem := Clay__GetHashMapItem(transitionData.elementId);
                    parentMapItem := Clay__GetHashMapItem(transitionData.parentId);
                    targetState := transitionData.targetState;
                    if (transitionData.state != .CLAY_TRANSITION_STATE_EXITING) {
                        targetState = Clay_TransitionData.{
                                mapItem.boundingBox,
                                currentElement.config.backgroundColor,
                                currentElement.config.overlayColor,
                                currentElement.config.border.color,
                                currentElement.config.border.width,
                        };
                    }
                    oldTargetState := transitionData.targetState;
                    transitionData.targetState = targetState;
                    if (mapItem.appearedThisFrame) {
                        if (currentElement.config.transition.enter.setInitialState && !(parentMapItem.appearedThisFrame && currentElement.config.transition.enter.trigger == .CLAY_TRANSITION_ENTER_SKIP_ON_FIRST_PARENT_FRAME)) {
                            transitionData.state = .CLAY_TRANSITION_STATE_ENTERING;
                            transitionData.initialState = currentElement.config.transition.enter.setInitialState(transitionData.targetState, currentElement.config.transition.properties);
                            transitionData.currentState = transitionData.initialState;
                            transitionData.activeProperties = currentElement.config.transition.properties;
                            Clay_ApplyTransitionedPropertiesToElement(currentElement, currentElement.config.transition.properties, transitionData.initialState, *mapItem.boundingBox, transitionData.reparented);
                        } else {
                            transitionData.initialState = targetState;
                            transitionData.currentState = targetState;
                            transitionData.activeProperties = .CLAY_TRANSITION_PROPERTY_NONE;
                        }
                    } else {
                        if (transitionData.state != .CLAY_TRANSITION_STATE_EXITING) {
                            parentScrollOffset := parentMapItem.layoutElement.config.clip.childOffset;
                            newRelativePosition := Clay_Vector2.{
                                mapItem.boundingBox.x - parentMapItem.boundingBox.x - parentScrollOffset.x,
                                mapItem.boundingBox.y - parentMapItem.boundingBox.y - parentScrollOffset.y,
                            };
                            oldRelativePosition := transitionData.oldParentRelativePosition;
                            transitionData.oldParentRelativePosition = newRelativePosition;
                            properties := currentElement.config.transition.properties;
                            newActiveProperties :Clay_TransitionProperty= .CLAY_TRANSITION_PROPERTY_NONE;
                            if (properties & .CLAY_TRANSITION_PROPERTY_X) {
                                // Don't trigger a transition if...
                                if (
                                    // The element's absolute position didn't change
                                    !Clay__FloatEqual(oldTargetState.boundingBox.x, targetState.boundingBox.x)
                                    // The element is still in the same parent container, and it's parent-relative position didn't change (parent moved)
                                    && (!(Clay__FloatEqual(oldRelativePosition.x, newRelativePosition.x)) || transitionData.reparented)
                                    // The position changed was triggered by the outer window resizing
                                    && !clay_context.rootResizedLastFrame
                                ) {
                                    newActiveProperties |= .CLAY_TRANSITION_PROPERTY_X;
                                }
                            }
                            if (properties & .CLAY_TRANSITION_PROPERTY_Y) {
                                // See extended comments above in PROPERTY_X for explanation
                                if (!Clay__FloatEqual(oldTargetState.boundingBox.y, targetState.boundingBox.y) && (!(Clay__FloatEqual(oldRelativePosition.y, newRelativePosition.y)) || transitionData.reparented) && !clay_context.rootResizedLastFrame) {
                                    newActiveProperties |= .CLAY_TRANSITION_PROPERTY_Y;
                                }
                            }
                            if (properties & .CLAY_TRANSITION_PROPERTY_WIDTH) {
                                if (!Clay__FloatEqual(oldTargetState.boundingBox.width, targetState.boundingBox.width) && !clay_context.rootResizedLastFrame) {
                                    newActiveProperties |= .CLAY_TRANSITION_PROPERTY_WIDTH;
                                }
                            }
                            if (properties & .CLAY_TRANSITION_PROPERTY_HEIGHT) {
                                if (!Clay__FloatEqual(oldTargetState.boundingBox.height, targetState.boundingBox.height) && !clay_context.rootResizedLastFrame) {
                                    newActiveProperties |= .CLAY_TRANSITION_PROPERTY_HEIGHT;
                                }
                            }
                            if (properties & .CLAY_TRANSITION_PROPERTY_BACKGROUND_COLOR) {
                                if (!Clay__MemCmp(cast(*char)*oldTargetState.backgroundColor, cast(*char)*targetState.backgroundColor, size_of(Clay_Color))) {
                                    newActiveProperties |= .CLAY_TRANSITION_PROPERTY_BACKGROUND_COLOR;
                                }
                            }
                            if (properties & .CLAY_TRANSITION_PROPERTY_OVERLAY_COLOR) {
                                if (!Clay__MemCmp(cast(*char)*oldTargetState.overlayColor, cast(*char)*targetState.overlayColor, size_of(Clay_Color))) {
                                    newActiveProperties |= .CLAY_TRANSITION_PROPERTY_OVERLAY_COLOR;
                                }
                            }
                            if (properties & .CLAY_TRANSITION_PROPERTY_BORDER_COLOR) {
                                if (!Clay__MemCmp(cast(*char)*oldTargetState.borderColor, cast(*char)*targetState.borderColor, size_of(Clay_Color))) {
                                    newActiveProperties |= .CLAY_TRANSITION_PROPERTY_BORDER_COLOR;
                                }
                            }
                            if (properties & .CLAY_TRANSITION_PROPERTY_BORDER_WIDTH) {
                                if (!Clay__MemCmp(cast(*char)*oldTargetState.borderWidth, cast(*char)*targetState.borderWidth, size_of(Clay_BorderWidth))) {
                                    newActiveProperties |= .CLAY_TRANSITION_PROPERTY_BORDER_WIDTH;
                                }
                            }

                            if (newActiveProperties != 0) {
                                transitionData.elapsedTime = 0;
                                transitionData.initialState = transitionData.currentState;
                                transitionData.state = .CLAY_TRANSITION_STATE_TRANSITIONING;
                                transitionData.activeProperties = cast(Clay_TransitionProperty)(transitionData.activeProperties | newActiveProperties);
                            }
                        }

                        if (transitionData.state == .CLAY_TRANSITION_STATE_IDLE) {
                            transitionData.initialState = targetState;
                            transitionData.currentState = targetState;
                            transitionData.targetState = targetState;
                            transitionData.activeProperties = .CLAY_TRANSITION_PROPERTY_NONE;
                        } else {
                            transitionComplete := true;
                            transitionComplete = currentElement.config.transition.handler(Clay_TransitionCallbackArguments.{
                                transitionData.state,
                                transitionData.initialState,
                                *transitionData.currentState,
                                targetState,
                                transitionData.elapsedTime,
                                currentElement.config.transition.duration,
                                transitionData.activeProperties
                            });

                            Clay_ApplyTransitionedPropertiesToElement(currentElement, transitionData.activeProperties, transitionData.currentState, *mapItem.boundingBox, transitionData.reparented);
                            transitionData.elapsedTime += deltaTime;

                            if (transitionComplete) {
                                if (transitionData.state == .CLAY_TRANSITION_STATE_ENTERING || transitionData.state == .CLAY_TRANSITION_STATE_TRANSITIONING) {transitionData.state = .CLAY_TRANSITION_STATE_IDLE;
                                    transitionData.elapsedTime = 0;
                                    transitionData.reparented = false;
                                    transitionData.activeProperties = .CLAY_TRANSITION_PROPERTY_NONE;
                                } else if (transitionData.state == .CLAY_TRANSITION_STATE_EXITING) {
                                    Array_RemoveSwapback(*clay_context.transitionDatas, xx i);
                                }
                            }
                        }
                    }
                }
            }

            if (clay_context.debugModeEnabled) {
                clay_context.warningsEnabled = false;
                Clay__RenderDebugView();
                clay_context.warningsEnabled = true;
            }

            if (clay_context.booleanWarnings.maxElementsExceeded) {
                message :Clay_String = CLAY_STRING("Clay Error: Debug view caused layout element count to exceed Clay__maxElementCount");
                Clay__AddRenderCommand(Clay_RenderCommand.{
                        boundingBox = .{clay_context.layoutDimensions.width / 2 - 59 * 4, clay_context.layoutDimensions.height / 2, 0, 0 },
                        renderData = .{text = .{stringContents = Clay_StringSlice.{length = message.length, chars = message.chars, baseChars = message.chars}, textColor = .{255, 0, 0, 255}, fontSize = 16}},
                        commandType = .CLAY_RENDER_COMMAND_TYPE_TEXT
                });
            } else {
                Clay__CalculateFinalLayout(deltaTime, true, true);
                Clay__CloneElementsWithExitTransition();
            }
        } else {
            if (clay_context.debugModeEnabled) {
                clay_context.warningsEnabled = false;
                Clay__RenderDebugView();
                clay_context.warningsEnabled = true;
            }

            if (clay_context.booleanWarnings.maxElementsExceeded) {
                message : Clay_String = CLAY_STRING("Clay Error: Debug view caused layout element count to exceed Clay__maxElementCount");
                Clay__AddRenderCommand(Clay_RenderCommand.{
                    boundingBox = .{clay_context.layoutDimensions.width / 2 - 59 * 4, clay_context.layoutDimensions.height / 2, 0, 0},
                    renderData = .{text = .{stringContents = Clay_StringSlice.{length = message.length, chars = message.chars, baseChars = message.chars}, textColor = {255, 0, 0, 255}, fontSize = 16}},
                    commandType = .CLAY_RENDER_COMMAND_TYPE_TEXT
                });
            } else {
                Clay__CalculateFinalLayout(deltaTime, false, true);
            }
        }
    }

    for i : 0..clay_context.layoutElementsHashMap.capacity-1 {
        currentElementIndex :int32_t= clay_context.layoutElementsHashMap.internalArray[i];
        previousElementIndex :int32_t= -1;
        while (currentElementIndex != -1) {
            currentItem := Array_Get(*clay_context.layoutElementsHashMapInternal, currentElementIndex);
            nextIndex :int32_t= currentItem.nextIndex;
            // Needs to be pruned
            if (currentItem.generation <= clay_context.generation) {
                // Delete the underlying item and add it to the freelist
                Array_Set(*clay_context.layoutElementsHashMapInternal, currentElementIndex, Clay_LayoutElementHashMapItem.{nextIndex = -1});
                Array_Add(*clay_context.layoutElementsHashMapFreeList, currentElementIndex);
                // If it's the very top of the bucket, rewrite the first bucket pointer
                if (previousElementIndex == -1) {
                    Array_Set(*clay_context.layoutElementsHashMap, i, nextIndex);
                    currentElementIndex = nextIndex;
                    previousElementIndex = -1;
                } else {
                    // Rewrite previous pointer
                    previousItem := Array_Get(*clay_context.layoutElementsHashMapInternal, previousElementIndex);
                    previousItem.nextIndex = nextIndex;
                    currentElementIndex = nextIndex;
                }
            } else {
                previousElementIndex = currentElementIndex;
                currentElementIndex = nextIndex;
            }
        }
    }

    return clay_context.renderCommands;
}

// Clay__CloseElement :: () -> void #foreign libclay;
Clay__CloseElement :: () {
    clay_context := Clay_GetCurrentContext();
    if (clay_context.booleanWarnings.maxElementsExceeded) {
        return;
    }
    openLayoutElement := Clay__GetOpenLayoutElement();
    layoutConfig := *openLayoutElement.config.layout;
    elementHasClipHorizontal :bool= openLayoutElement.config.clip.horizontal;
    elementHasClipVertical :bool= openLayoutElement.config.clip.vertical;
    if (elementHasClipHorizontal || elementHasClipVertical || openLayoutElement.config.floating.attachTo != .CLAY_ATTACH_TO_NONE) {
        clay_context.openClipElementStack.length -= 1;
    }

    leftRightPadding :float= cast(float)(layoutConfig.padding.left + layoutConfig.padding.right);
    topBottomPadding :float= cast(float)(layoutConfig.padding.top + layoutConfig.padding.bottom);

    // Attach children to the current open element
    openLayoutElement.children.elements = *clay_context.layoutElementChildren.internalArray[clay_context.layoutElementChildren.length];
    if (layoutConfig.layoutDirection == .CLAY_LEFT_TO_RIGHT) {
        openLayoutElement.dimensions.width = leftRightPadding;
        openLayoutElement.minDimensions.width = leftRightPadding;
        for i : 0..cast(s32)openLayoutElement.children.length-1 {
            childIndex :int32_t= Array_GetValue(*clay_context.layoutElementChildrenBuffer, cast(s32)clay_context.layoutElementChildrenBuffer.length - openLayoutElement.children.length + i);
            child := Array_Get(*clay_context.layoutElements, childIndex);
            openLayoutElement.dimensions.width += child.dimensions.width;
            openLayoutElement.dimensions.height = CLAY__MAX(openLayoutElement.dimensions.height, child.dimensions.height + topBottomPadding);
            // Minimum size of child elements doesn't matter to clip containers as they can shrink and hide their contents
            if (!elementHasClipHorizontal) {
                openLayoutElement.minDimensions.width += child.minDimensions.width;
            }
            if (!elementHasClipVertical) {
                openLayoutElement.minDimensions.height = CLAY__MAX(openLayoutElement.minDimensions.height, child.minDimensions.height + topBottomPadding);
            }
            Array_Add(*clay_context.layoutElementChildren, childIndex);
        }
        childGap :float= cast(float)(CLAY__MAX(openLayoutElement.children.length - 1, 0) * layoutConfig.childGap);
        openLayoutElement.dimensions.width += childGap;
        if (!elementHasClipHorizontal) {
            openLayoutElement.minDimensions.width += childGap;
        }
    }
    else if (layoutConfig.layoutDirection == .CLAY_TOP_TO_BOTTOM) {
        openLayoutElement.dimensions.height = topBottomPadding;
        openLayoutElement.minDimensions.height = topBottomPadding;
        for i : 0..cast(s32)openLayoutElement.children.length-1 {
            childIndex := Array_GetValue(*clay_context.layoutElementChildrenBuffer, cast(s32)clay_context.layoutElementChildrenBuffer.length - openLayoutElement.children.length + i);
            child := Array_Get(*clay_context.layoutElements, childIndex);
            openLayoutElement.dimensions.height += child.dimensions.height;
            openLayoutElement.dimensions.width = CLAY__MAX(openLayoutElement.dimensions.width, child.dimensions.width + leftRightPadding);
            // Minimum size of child elements doesn't matter to clip containers as they can shrink and hide their contents
            if (!elementHasClipVertical) {
                openLayoutElement.minDimensions.height += child.minDimensions.height;
            }
            if (!elementHasClipHorizontal) {
                openLayoutElement.minDimensions.width = CLAY__MAX(openLayoutElement.minDimensions.width, child.minDimensions.width + leftRightPadding);
            }
            Array_Add(*clay_context.layoutElementChildren, childIndex);
        }
        childGap :float= cast(float)(CLAY__MAX(openLayoutElement.children.length - 1, 0) * layoutConfig.childGap);
        openLayoutElement.dimensions.height += childGap;
        if (!elementHasClipVertical) {
            openLayoutElement.minDimensions.height += childGap;
        }
    }

    clay_context.layoutElementChildrenBuffer.length -= openLayoutElement.children.length;

    // Clamp element min and max width to the values configured in the layout
    if (layoutConfig.sizing.width.type != .CLAY__SIZING_TYPE_PERCENT) {
        if (layoutConfig.sizing.width.size.minMax.max <= 0) { // Set the max size if the user didn't specify, makes calculations easier
            layoutConfig.sizing.width.size.minMax.max = CLAY__MAXFLOAT;
        }
        openLayoutElement.dimensions.width = CLAY__MIN(CLAY__MAX(openLayoutElement.dimensions.width, layoutConfig.sizing.width.size.minMax.min), layoutConfig.sizing.width.size.minMax.max);
        openLayoutElement.minDimensions.width = CLAY__MIN(CLAY__MAX(openLayoutElement.minDimensions.width, layoutConfig.sizing.width.size.minMax.min), layoutConfig.sizing.width.size.minMax.max);
    } else {
        openLayoutElement.dimensions.width = 0;
    }

    // Clamp element min and max height to the values configured in the layout
    if (layoutConfig.sizing.height.type != .CLAY__SIZING_TYPE_PERCENT) {
        if (layoutConfig.sizing.height.size.minMax.max <= 0) { // Set the max size if the user didn't specify, makes calculations easier
            layoutConfig.sizing.height.size.minMax.max = CLAY__MAXFLOAT;
        }
        openLayoutElement.dimensions.height = CLAY__MIN(CLAY__MAX(openLayoutElement.dimensions.height, layoutConfig.sizing.height.size.minMax.min), layoutConfig.sizing.height.size.minMax.max);
        openLayoutElement.minDimensions.height = CLAY__MIN(CLAY__MAX(openLayoutElement.minDimensions.height, layoutConfig.sizing.height.size.minMax.min), layoutConfig.sizing.height.size.minMax.max);
    } else {
        openLayoutElement.dimensions.height = 0;
    }

    Clay__UpdateAspectRatioBox(openLayoutElement);

    elementIsFloating :bool= openLayoutElement.config.floating.attachTo != .CLAY_ATTACH_TO_NONE;

    // Close the currently open element
    closingElementIndex :int32_t= Array_RemoveSwapback(*clay_context.openLayoutElementStack, cast(s32)clay_context.openLayoutElementStack.length - 1);

    // Get the currently open parent
    openLayoutElement = Clay__GetOpenLayoutElement();

    if (clay_context.openLayoutElementStack.length > 1) {
        if(elementIsFloating) {
            openLayoutElement.floatingChildrenCount += 1;
            return;
        }
        openLayoutElement.children.length += 1;
        Array_Add(*clay_context.layoutElementChildrenBuffer, closingElementIndex);
    }
}

Clay__GetOpenLayoutElement :: () -> *Clay_LayoutElement {
    clay_context := Clay_GetCurrentContext();
    return Array_Get(*clay_context.layoutElements, Array_GetValue(*clay_context.openLayoutElementStack, clay_context.openLayoutElementStack.length - 1));
}

Clay_GetOpenElementId :: () -> uint32_t {
    return Clay__GetOpenLayoutElement().id;
}

Clay_SetQueryScrollOffsetFunction :: (queryScrollOffsetFunction : (elementId : uint32_t, userData : *void) -> (Clay_Vector2) #c_call, userData : *void) {
    clay_context := Clay_GetCurrentContext();
    Clay__QueryScrollOffset = queryScrollOffsetFunction;
    clay_context.queryScrollOffsetUserData = userData;
}

// Clay__GetParentElement :: () -> *Clay_LayoutElement #foreign libclay;
Clay__GetParentElement :: () -> *Clay_LayoutElement {
    clay_context := Clay_GetCurrentContext();
    return Array_Get(*clay_context.layoutElements, Array_GetValue(*clay_context.openLayoutElementStack, clay_context.openLayoutElementStack.length - 2));
}

Clay__GetParentElementId :: () -> uint32_t {
    return Clay__GetParentElement().id;
}

// Clay__ConfigureOpenElement :: (config : Clay_ElementDeclaration) -> void #foreign libclay;
Clay__ConfigureOpenElement :: (declaration : Clay_ElementDeclaration) {
    clay_context := Clay_GetCurrentContext();
    openLayoutElement := Clay__GetOpenLayoutElement();
    openLayoutElement.config = declaration;
    if ((declaration.layout.sizing.width.type == .CLAY__SIZING_TYPE_PERCENT && declaration.layout.sizing.width.size.percent > 1) || (declaration.layout.sizing.height.type == .CLAY__SIZING_TYPE_PERCENT && declaration.layout.sizing.height.size.percent > 1)) {
        clay_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
            errorType = .CLAY_ERROR_TYPE_PERCENTAGE_OVER_1,
            errorText = CLAY_STRING("An element was configured with CLAY_SIZING_PERCENT, but the provided percentage value was over 1.0. Clay expects a value between 0 and 1, i.e. 20% is 0.2."),
            userData = clay_context.errorHandler.userData
        });
    }

    if (declaration.floating.attachTo != .CLAY_ATTACH_TO_NONE) {
        floatingConfig := *openLayoutElement.config.floating;
        // This looks dodgy but because of the auto generated root element the depth of the tree will always be at least 2 here
        hierarchicalParent := Array_Get(*clay_context.layoutElements, Array_GetValue(*clay_context.openLayoutElementStack, clay_context.openLayoutElementStack.length - 2));
        if (hierarchicalParent) {
            clipElementId :int32_t= 0;
            if (declaration.floating.attachTo == .CLAY_ATTACH_TO_PARENT) {
                // Attach to the element's direct hierarchical parent
                floatingConfig.parentId = hierarchicalParent.id;
                if (clay_context.openClipElementStack.length > 0) {
                    clipElementId = Array_GetValue(*clay_context.openClipElementStack, cast(s32)clay_context.openClipElementStack.length - 1);
                }
            } else if (declaration.floating.attachTo == .CLAY_ATTACH_TO_ELEMENT_WITH_ID) {
                parentItem := Clay__GetHashMapItem(floatingConfig.parentId);
                if (parentItem == DEFAULT_PTR(Clay_LayoutElementHashMapItem)) {
                    clay_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
                        errorType = .CLAY_ERROR_TYPE_FLOATING_CONTAINER_PARENT_NOT_FOUND,
                        errorText = CLAY_STRING("A floating element was declared with a parentId, but no element with that ID was found."),
                        userData = clay_context.errorHandler.userData
                    });
                } else {
                    clipElementId = Array_GetValue(*clay_context.layoutElementClipElementIds, cast(int32_t)(parentItem.layoutElement - clay_context.layoutElements.internalArray));
                }
            } else if (declaration.floating.attachTo == .CLAY_ATTACH_TO_ROOT) {
                floatingConfig.parentId = Clay__HashString(CLAY_STRING("Clay__RootContainer"), 0).id;
            }
            if (declaration.floating.clipTo == .CLAY_CLIP_TO_NONE) {
                clipElementId = 0;
            }
            currentElementIndex :int32_t= Array_GetValue(*clay_context.openLayoutElementStack, clay_context.openLayoutElementStack.length - 1);
            Array_Set(*clay_context.layoutElementClipElementIds, currentElementIndex, clipElementId);
            Array_Add(*clay_context.openClipElementStack, clipElementId);
            Array_Add(*clay_context.layoutElementTreeRoots, Clay__LayoutElementTreeRoot.{
                layoutElementIndex = Array_GetValue(*clay_context.openLayoutElementStack, clay_context.openLayoutElementStack.length - 1),
                parentId = floatingConfig.parentId,
                clipElementId = cast,trunc(u32)clipElementId,
                zIndex = floatingConfig.zIndex,
            });
        }
    }

    if (declaration.clip.horizontal || declaration.clip.vertical) {
        Array_Add(*clay_context.openClipElementStack, cast,trunc(s32)openLayoutElement.id);
        // Retrieve or create cached data to track scroll position across frames
        scrollOffset :*Clay__ScrollContainerDataInternal= CLAY__NULL;
        for i : 0..cast(int)clay_context.scrollContainerDatas.length-1 {
            mapping := Array_Get(*clay_context.scrollContainerDatas, cast(int32_t)i);
            if (openLayoutElement.id == mapping.elementId) {
                scrollOffset = mapping;
                scrollOffset.layoutElement = openLayoutElement;
                scrollOffset.openThisFrame = true;
            }
        }
        if (!scrollOffset) {
            scrollOffset = Array_Add(*clay_context.scrollContainerDatas, Clay__ScrollContainerDataInternal.{layoutElement = openLayoutElement, scrollOrigin = .{-1, -1}, elementId = openLayoutElement.id, openThisFrame = true});
        }
        if (clay_context.externalScrollHandlingEnabled) {
            scrollOffset.scrollPosition = Clay__QueryScrollOffset(scrollOffset.elementId, clay_context.queryScrollOffsetUserData);
        }
    }
    // Setup data to track transitions across frames
    if (declaration.transition.handler) {
        transitionData :*Clay__TransitionDataInternal= CLAY__NULL;
        parentElement := Clay__GetParentElement();
        for i : 0..cast(int)clay_context.transitionDatas.length-1 {
            existingData := Array_Get(*clay_context.transitionDatas, cast(s32)i);
            if (openLayoutElement.id == existingData.elementId) {
                if (existingData.state == .CLAY_TRANSITION_STATE_EXITING) {
                    existingData.state = .CLAY_TRANSITION_STATE_IDLE;
                    hashMapItem := Clay__GetHashMapItem(openLayoutElement.id);
                    hashMapItem.appearedThisFrame = false;
                }
                transitionData = existingData;
                transitionData.elementThisFrame = openLayoutElement;
                if (transitionData.parentId != parentElement.id) {
                    transitionData.reparented = true;
                }
                transitionData.parentId = parentElement.id;
                transitionData.siblingIndex = parentElement.children.length;
                transitionData.transitionOut = !!declaration.transition.exit.setFinalState;
            }
        }
        if (!transitionData) {
            transitionData = Array_Add(*clay_context.transitionDatas, Clay__TransitionDataInternal.{
                elementThisFrame = openLayoutElement,
                elementId = openLayoutElement.id,
                parentId = parentElement.id,
                siblingIndex = parentElement.children.length,
                transitionOut = !!declaration.transition.exit.setFinalState
            });
        }
    }
}

// Clay__MemCmp :: (s1 : *u8, s2 : *u8, length : int32_t) -> bool #foreign libclay;
Clay__MemCmp :: (s1 : *char, s2 : *char, length : int32_t) -> bool {
    for i : 0..length-1 {
        if (s1[i] != s2[i]) {
            return false;
        }
    }
    return true;
}

// Clay__HashStringContentsWithConfig :: (text : *Clay_String, config : *Clay_TextElementConfig) -> uint32_t #foreign libclay;
Clay__HashStringContentsWithConfig :: (text : *Clay_String, config : *Clay_TextElementConfig) -> uint32_t {
    hash :uint32_t= 0;
    if (text.isStaticallyAllocated) {
        hash += cast,trunc(uint32_t)cast(uintptr_t)text.chars;
        hash += (hash << 10);
        hash ^= (hash >> 6);
        hash += cast,trunc(uint32_t)text.length;
        hash += (hash << 10);
        hash ^= (hash >> 6);
    } else {
        hash = cast,trunc(u32)Clay__HashData(cast(*u8)text.chars, cast(size_t)text.length) % UINT32_MAX;
    }

    hash += config.fontId;
    hash += (hash << 10);
    hash ^= (hash >> 6);

    hash += config.fontSize;
    hash += (hash << 10);
    hash ^= (hash >> 6);

    hash += config.letterSpacing;
    hash += (hash << 10);
    hash ^= (hash >> 6);

    hash += (hash << 3);
    hash ^= (hash >> 11);
    hash += (hash << 15);
    return hash + 1; // Reserve the hash result of zero as "null id"
}

// Clay__AddMeasuredWord :: (word : Clay__MeasuredWord, previousWord : *Clay__MeasuredWord) -> *Clay__MeasuredWord #foreign libclay;;
Clay__AddMeasuredWord :: (word : Clay__MeasuredWord, previousWord : *Clay__MeasuredWord) -> *Clay__MeasuredWord {
    clay_context := Clay_GetCurrentContext();
    if (clay_context.measuredWordsFreeList.length > 0) {
        newItemIndex :uint32_t= cast(uint32_t)Array_GetValue(*clay_context.measuredWordsFreeList, cast(s32)clay_context.measuredWordsFreeList.length - 1);
        clay_context.measuredWordsFreeList.length -= 1;
        Array_Set(*clay_context.measuredWords, cast(s32)newItemIndex, word);
        previousWord.next = cast(int32_t)newItemIndex;
        return Array_Get(*clay_context.measuredWords, cast(s32)newItemIndex);
    } else {
        previousWord.next = cast(int32_t)clay_context.measuredWords.length;
        return Array_Add(*clay_context.measuredWords, word);
    }
}

// Clay__MeasureTextCached :: (text : *Clay_String, config : *Clay_TextElementConfig) -> *Clay__MeasureTextCacheItem #foreign libclay;
Clay__MeasureTextCached :: (text : *Clay_String, config : *Clay_TextElementConfig) -> *Clay__MeasureTextCacheItem {
    clay_context := Clay_GetCurrentContext();
    Clay__MeasureText := Clay_GetMeasureTextFunction();

    CLAY__SPACECHAR := CLAY_STRING(" ");

    #if !CLAY_WASM {
        if (!Clay__MeasureText) {
            if (!clay_context.booleanWarnings.textMeasurementFunctionNotSet) {
                clay_context.booleanWarnings.textMeasurementFunctionNotSet = true;
                clay_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
                    errorType = .CLAY_ERROR_TYPE_TEXT_MEASUREMENT_FUNCTION_NOT_PROVIDED,
                    errorText = CLAY_STRING("Clay's internal MeasureText function is null. You may have forgotten to call Clay_SetMeasureTextFunction(), or passed a NULL function pointer by mistake."),
                    userData = clay_context.errorHandler.userData
                });
            }
            return DEFAULT_PTR(Clay__MeasureTextCacheItem);
        }        
    }
    
    id :uint32_t= Clay__HashStringContentsWithConfig(text, config);
    hashBucket :uint32_t= id % cast(u32)(clay_context.maxMeasureTextCacheWordCount / 32);
    elementIndexPrevious :int32_t= 0;
    elementIndex :int32_t= clay_context.measureTextHashMap.internalArray[hashBucket];
    while (elementIndex != 0) {
        hashEntry := Array_Get(*clay_context.measureTextHashMapInternal, elementIndex);
        if (hashEntry.id == id) {
            hashEntry.generation = clay_context.generation;
            return hashEntry;
        }
        // This element hasn't been seen in a few frames, delete the hash map item
        if (clay_context.generation - hashEntry.generation > 2) {
            // Add all the measured words that were included in this measurement to the freelist
            nextWordIndex :int32_t= hashEntry.measuredWordsStartIndex;
            while (nextWordIndex != -1) {
                measuredWord := Array_Get(*clay_context.measuredWords, nextWordIndex);
                Array_Add(*clay_context.measuredWordsFreeList, nextWordIndex);
                nextWordIndex = measuredWord.next;
            }

            nextIndex :int32_t= hashEntry.nextIndex;
            Array_Set(*clay_context.measureTextHashMapInternal, elementIndex, Clay__MeasureTextCacheItem.{measuredWordsStartIndex = -1});
            Array_Add(*clay_context.measureTextHashMapInternalFreeList, elementIndex);
            if (elementIndexPrevious == 0) {
                clay_context.measureTextHashMap.internalArray[hashBucket] = nextIndex;
            } else {
                previousHashEntry := Array_Get(*clay_context.measureTextHashMapInternal, elementIndexPrevious);
                previousHashEntry.nextIndex = nextIndex;
            }
            elementIndex = nextIndex;
        } else {
            elementIndexPrevious = elementIndex;
            elementIndex = hashEntry.nextIndex;
        }
    }

    newItemIndex :int32_t= 0;
    newCacheItem := Clay__MeasureTextCacheItem.{measuredWordsStartIndex = -1, id = id, generation = clay_context.generation};
    measured : *Clay__MeasureTextCacheItem = NULL;
    if (clay_context.measureTextHashMapInternalFreeList.length > 0) {
        newItemIndex = Array_GetValue(*clay_context.measureTextHashMapInternalFreeList, clay_context.measureTextHashMapInternalFreeList.length - 1);
        clay_context.measureTextHashMapInternalFreeList.length -= 1;
        Array_Set(*clay_context.measureTextHashMapInternal, newItemIndex, newCacheItem);
        measured = Array_Get(*clay_context.measureTextHashMapInternal, newItemIndex);
    } else {
        if (clay_context.measureTextHashMapInternal.length == clay_context.measureTextHashMapInternal.capacity - 1) {
            if (!clay_context.booleanWarnings.maxTextMeasureCacheExceeded) {
                clay_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
                    errorType = .CLAY_ERROR_TYPE_ELEMENTS_CAPACITY_EXCEEDED,
                    errorText = CLAY_STRING("Clay ran out of capacity while attempting to measure text elements. Try using Clay_SetMaxElementCount() with a higher value."),
                    userData = clay_context.errorHandler.userData
                });
                clay_context.booleanWarnings.maxTextMeasureCacheExceeded = true;
            }
            return DEFAULT_PTR(Clay__MeasureTextCacheItem);
        }
        measured = Array_Add(*clay_context.measureTextHashMapInternal, newCacheItem);
        newItemIndex = clay_context.measureTextHashMapInternal.length - 1;
    }

    start :int32_t= 0;
    end :int32_t= 0;
    lineWidth :float= 0;
    measuredWidth :float= 0;
    measuredHeight :float= 0;
    spaceWidth :float= Clay__MeasureText(Clay_StringSlice.{length = 1, chars = CLAY__SPACECHAR.chars, baseChars = CLAY__SPACECHAR.chars}, config, clay_context.measureTextUserData).width;
    tempWord := Clay__MeasuredWord.{next = -1};
    previousWord :*Clay__MeasuredWord= *tempWord;
    while (end < text.length) {
        if (clay_context.measuredWords.length == clay_context.measuredWords.capacity - 1) {
            if (!clay_context.booleanWarnings.maxTextMeasureCacheExceeded) {
                clay_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
                    errorType = .CLAY_ERROR_TYPE_TEXT_MEASUREMENT_CAPACITY_EXCEEDED,
                    errorText = CLAY_STRING("Clay has run out of space in it's internal text measurement cache. Try using Clay_SetMaxMeasureTextCacheWordCount() (default 16384, with 1 unit storing 1 measured word)."),
                    userData = clay_context.errorHandler.userData
                });
                clay_context.booleanWarnings.maxTextMeasureCacheExceeded = true;
            }
            return DEFAULT_PTR(Clay__MeasureTextCacheItem);;
        }
        current :char= text.chars[end];
        if (current == #char" " || current == #char"\n") {
            length :int32_t= end - start;
            dimensions : Clay_Dimensions;
            if (length > 0) {
                dimensions = Clay__MeasureText(Clay_StringSlice.{length = length, chars = *text.chars[start], baseChars = text.chars}, config, clay_context.measureTextUserData);
            }
            measured.minWidth = CLAY__MAX(dimensions.width, measured.minWidth);
            measuredHeight = CLAY__MAX(measuredHeight, dimensions.height);
            if (current == #char" ") {
                dimensions.width += spaceWidth;
                previousWord = Clay__AddMeasuredWord(Clay__MeasuredWord.{startOffset = start, length = length + 1, width = dimensions.width, next = -1}, previousWord);
                lineWidth += dimensions.width;
            }
            if (current == #char"\n") {
                if (length > 0) {
                    previousWord = Clay__AddMeasuredWord(Clay__MeasuredWord.{startOffset = start, length = length, width = dimensions.width, next = -1}, previousWord);
                }
                previousWord = Clay__AddMeasuredWord(Clay__MeasuredWord.{startOffset = end + 1, length = 0, width = 0, next = -1}, previousWord);
                lineWidth += dimensions.width;
                measuredWidth = CLAY__MAX(lineWidth, measuredWidth);
                measured.containsNewlines = true;
                lineWidth = 0;
            }
            start = end + 1;
        }
        end += 1;
    }
    if (end - start > 0) {
        dimensions :Clay_Dimensions= Clay__MeasureText(Clay_StringSlice.{length = end - start, chars = *text.chars[start], baseChars = text.chars}, config, clay_context.measureTextUserData);
        Clay__AddMeasuredWord(Clay__MeasuredWord.{startOffset = start, length = end - start, width = dimensions.width, next = -1}, previousWord);
        lineWidth += dimensions.width;
        measuredHeight = CLAY__MAX(measuredHeight, dimensions.height);
        measured.minWidth = CLAY__MAX(dimensions.width, measured.minWidth);
    }
    measuredWidth = CLAY__MAX(lineWidth, measuredWidth) - config.letterSpacing;

    measured.measuredWordsStartIndex = tempWord.next;
    measured.unwrappedDimensions.width = measuredWidth;
    measured.unwrappedDimensions.height = measuredHeight;

    if (elementIndexPrevious != 0) {
        Array_Get(*clay_context.measureTextHashMapInternal, elementIndexPrevious).nextIndex = newItemIndex;
    } else {
        clay_context.measureTextHashMap.internalArray[hashBucket] = newItemIndex;
    }
    return measured;
}

// Clay__HashNumber :: (offset : uint32_t, seed : uint32_t) -> Clay_ElementId #foreign libclay;
Clay__HashNumber :: (offset : uint32_t, seed : uint32_t) -> Clay_ElementId {
    hash :uint32_t= seed;
    hash += (offset + 48);
    hash += (hash << 10);
    hash ^= (hash >> 6);

    hash += (hash << 3);
    hash ^= (hash >> 11);
    hash += (hash << 15);
    return Clay_ElementId.{id = hash + 1, offset = offset, baseId = seed, stringId = .{}}; // Reserve the hash result of zero as "null id"
}

// Clay__OpenTextElement :: (text : Clay_String, textConfig : Clay_TextElementConfig) -> void #foreign libclay;
Clay__OpenTextElement :: (text : Clay_String, textConfig : Clay_TextElementConfig) {
    clay_context := Clay_GetCurrentContext();
    if (clay_context.layoutElements.length == clay_context.layoutElements.capacity - 1 || clay_context.booleanWarnings.maxElementsExceeded) {
        clay_context.booleanWarnings.maxElementsExceeded = true;
        return;
    }
    parentElement := Clay__GetOpenLayoutElement();

    layoutElement := Clay_LayoutElement.{textConfig = textConfig, isTextElement = true};
    textElement := Array_Add(*clay_context.layoutElements, layoutElement);
    if (clay_context.openClipElementStack.length > 0) {
        Array_Set(*clay_context.layoutElementClipElementIds, clay_context.layoutElements.length - 1, Array_GetValue(*clay_context.openClipElementStack, cast(s32)clay_context.openClipElementStack.length - 1));
    } else {
        Array_Set(*clay_context.layoutElementClipElementIds, clay_context.layoutElements.length - 1, 0);
    }

    Array_Add(*clay_context.layoutElementChildrenBuffer, clay_context.layoutElements.length - 1);
    textMeasured := Clay__MeasureTextCached(*text, *textConfig);
    elementId := Clay__HashNumber(parentElement.children.length + parentElement.floatingChildrenCount, parentElement.id);
    textElement.id = elementId.id;
    Clay__AddHashMapItem(elementId, textElement);
    Array_Add(*clay_context.layoutElementIdStrings, elementId.stringId);
    textDimensions := Clay_Dimensions.{width = textMeasured.unwrappedDimensions.width, height = ifx textConfig.lineHeight > 0 then cast(float)textConfig.lineHeight else textMeasured.unwrappedDimensions.height};
    textElement.dimensions = textDimensions;
    textElement.minDimensions = Clay_Dimensions.{width = textMeasured.minWidth, height = textDimensions.height};
    textElement.textElementData = Clay__TextElementData.{text = text, preferredDimensions = textMeasured.unwrappedDimensions};
    parentElement.children.length += 1;
}

// Clay__HashString :: (key : Clay_String, seed : uint32_t) -> Clay_ElementId #foreign libclay;
Clay__HashString :: (key : Clay_String, seed : uint32_t) -> Clay_ElementId {
    hash :uint32_t= seed;

    for i : 0..key.length-1 {
        hash += key.chars[i];
        hash += (hash << 10);
        hash ^= (hash >> 6);
    }

    hash += (hash << 3);
    hash ^= (hash >> 11);
    hash += (hash << 15);
    return Clay_ElementId.{id = hash + 1, offset = 0, baseId = hash + 1, stringId = key}; // Reserve the hash result of zero as "null id"
}

// Clay__OpenElementWithId :: (elementId :Clay_ElementId) -> void #foreign libclay;
Clay__OpenElementWithId :: (elementId :Clay_ElementId) {
    clay_context := Clay_GetCurrentContext();
    if (clay_context.layoutElements.length == clay_context.layoutElements.capacity - 1 || clay_context.booleanWarnings.maxElementsExceeded) {
        clay_context.booleanWarnings.maxElementsExceeded = true;
        return;
    }
    layoutElement : Clay_LayoutElement;
    layoutElement.id = elementId.id;
    openLayoutElement := Array_Add(*clay_context.layoutElements, layoutElement);
    Array_Add(*clay_context.openLayoutElementStack, clay_context.layoutElements.length - 1);
    Clay__AddHashMapItem(elementId, openLayoutElement);
    Array_Add(*clay_context.layoutElementIdStrings, elementId.stringId);
    if (clay_context.openClipElementStack.length > 0) {
        Array_Set(*clay_context.layoutElementClipElementIds, clay_context.layoutElements.length - 1, Array_GetValue(*clay_context.openClipElementStack, cast(s32)clay_context.openClipElementStack.length - 1));
    } else {
        Array_Set(*clay_context.layoutElementClipElementIds, clay_context.layoutElements.length - 1, 0);
    }
}

Clay_Hovered :: () -> bool {
    clay_context := Clay_GetCurrentContext();
    if (clay_context.booleanWarnings.maxElementsExceeded) {
        return false;
    }
    openLayoutElement := Clay__GetOpenLayoutElement();
    for i : 0..clay_context.pointerOverIds.length-1 {
        if (Array_Get(*clay_context.pointerOverIds, i).id == openLayoutElement.id) {
            return true;
        }
    }
    return false;
}

Clay__PointIsInsideRect :: (point : Clay_Vector2, rect : Clay_BoundingBox) -> bool {
    return point.x >= rect.x && point.x <= rect.x + rect.width && point.y >= rect.y && point.y <= rect.y + rect.height;
}

// Clay_SetPointerState :: (position : Clay_Vector2, pointerDown : bool) -> void #foreign libclay;
Clay_SetPointerState :: (position : Clay_Vector2, isPointerDown : bool) {
    clay_context := Clay_GetCurrentContext();
    if (clay_context.booleanWarnings.maxElementsExceeded) {
        return;
    }
    clay_context.pointerInfo.position = position;
    clay_context.pointerOverIds.length = 0;
    dfsBuffer := clay_context.layoutElementChildrenBuffer;
    for < rootIndex : 0..cast(int)clay_context.layoutElementTreeRoots.length-1 {
        dfsBuffer.length = 0;
        root := Array_Get(*clay_context.layoutElementTreeRoots, cast(s32)rootIndex);
        Array_Add(*dfsBuffer, cast(int32_t)root.layoutElementIndex);
        clay_context.treeNodeVisited.internalArray[0] = false;
        found :bool= false;
        skipTree :bool= false;
        while (dfsBuffer.length > 0) {
            if (clay_context.treeNodeVisited.internalArray[dfsBuffer.length - 1]) {
                dfsBuffer.length -= 1;
                continue;
            }
            clay_context.treeNodeVisited.internalArray[dfsBuffer.length - 1] = true;
            currentElement := Array_Get(*clay_context.layoutElements, Array_GetValue(*dfsBuffer, cast(s32)dfsBuffer.length - 1));

            mapItem := Clay__GetHashMapItem(currentElement.id); // TODO think of a way around this, maybe the fact that it's essentially a binary tree limits the cost, but the worst case is not great
            clipElementId :int32_t= Array_GetValue(*clay_context.layoutElementClipElementIds, cast(int32_t)(currentElement - clay_context.layoutElements.internalArray));
            clipItem := Clay__GetHashMapItem(cast,trunc(u32)clipElementId);
            // This check skips mouse interactions for elements that are currently "exit transitioning"
            if (mapItem && mapItem.generation > clay_context.generation) {
                // Conditionally skip mouse interactions on non-exit transitions, based on user config
                if (!currentElement.isTextElement && currentElement.config.transition.handler) {
                    for I : 0..clay_context.transitionDatas.length-1 {
                        data := Array_Get(*clay_context.transitionDatas, I);
                        if (data.elementId == currentElement.id) {
                            if (currentElement.config.transition.interactionHandling == .CLAY_TRANSITION_DISABLE_INTERACTIONS_WHILE_TRANSITIONING_POSITION) {
                                if (data.state == .CLAY_TRANSITION_STATE_EXITING || data.state == .CLAY_TRANSITION_STATE_ENTERING || ((data.activeProperties & .CLAY_TRANSITION_PROPERTY_POSITION) && data.state == .CLAY_TRANSITION_STATE_TRANSITIONING)) {
                                    skipTree = true;
                                }
                            } else if (currentElement.config.transition.interactionHandling == .CLAY_TRANSITION_ALLOW_INTERACTIONS_WHILE_TRANSITIONING_POSITION) {
                                if (data.state == .CLAY_TRANSITION_STATE_EXITING) {
                                    skipTree = true;
                                }
                            }
                        }
                    }
                }

                if (skipTree) {
                    dfsBuffer.length -= 1;
                    continue;
                }

                elementBox := mapItem.boundingBox;
                elementBox.x -= root.pointerOffset.x;
                elementBox.y -= root.pointerOffset.y;
                if ((Clay__PointIsInsideRect(position, elementBox)) && (clipElementId == 0 || (Clay__PointIsInsideRect(position, clipItem.boundingBox)) || clay_context.externalScrollHandlingEnabled)) {
                    if (!skipTree) {
                        if (mapItem.onHoverFunction) {
                            mapItem.onHoverFunction(mapItem.elementId, clay_context.pointerInfo, mapItem.hoverFunctionUserData);
                        }
                        Array_Add(*clay_context.pointerOverIds, mapItem.elementId);
                    }
                    found = true;
                }

                for i : 0..cast(int)currentElement.children.length-1 {
                    Array_Add(*dfsBuffer, currentElement.children.elements[i]);
                    clay_context.treeNodeVisited.internalArray[dfsBuffer.length - 1] = false; // TODO needs to be ranged checked
                }
            } else {
                dfsBuffer.length -= 1;
            }
        }

        rootElement := Array_Get(*clay_context.layoutElements, root.layoutElementIndex);
        if (found && rootElement.config.floating.attachTo != .CLAY_ATTACH_TO_NONE && rootElement.config.floating.pointerCaptureMode == .CLAY_POINTER_CAPTURE_MODE_CAPTURE) {
            break;
        }
    }

    if (isPointerDown) {
        if (clay_context.pointerInfo.state == .CLAY_POINTER_DATA_PRESSED_THIS_FRAME) {
            clay_context.pointerInfo.state = .CLAY_POINTER_DATA_PRESSED;
        } else if (clay_context.pointerInfo.state != .CLAY_POINTER_DATA_PRESSED) {
            clay_context.pointerInfo.state = .CLAY_POINTER_DATA_PRESSED_THIS_FRAME;
        }
    } else {
        if (clay_context.pointerInfo.state == .CLAY_POINTER_DATA_RELEASED_THIS_FRAME) {
            clay_context.pointerInfo.state = .CLAY_POINTER_DATA_RELEASED;
        } else if (clay_context.pointerInfo.state != .CLAY_POINTER_DATA_RELEASED)  {
            clay_context.pointerInfo.state = .CLAY_POINTER_DATA_RELEASED_THIS_FRAME;
        }
    }
}

// Clay_SetLayoutDimensions :: (dimensions : Clay_Dimensions) -> void #foreign libclay;

// Clay_GetScrollOffset :: () -> Clay_Vector2 #foreign libclay;
Clay_GetScrollOffset :: () -> Clay_Vector2 {
    clay_context := Clay_GetCurrentContext();
    if (clay_context.booleanWarnings.maxElementsExceeded) {
        return .{};
    }
    openLayoutElement := Clay__GetOpenLayoutElement();
    for i : 0..clay_context.scrollContainerDatas.length-1 {
        mapping := Array_Get(*clay_context.scrollContainerDatas, i);
        if (mapping.elementId == openLayoutElement.id) {
            return mapping.scrollPosition;
        }
    }
    return .{};
}

// Clay_GetScrollContainerData :: (id : Clay_ElementId) -> Clay_ScrollContainerData #foreign libclay;
Clay_GetScrollContainerData :: (id : Clay_ElementId) -> Clay_ScrollContainerData {
    clay_context := Clay_GetCurrentContext();
    for i : 0..clay_context.scrollContainerDatas.length-1 {
        scrollContainerData := Array_Get(*clay_context.scrollContainerDatas, i);
        if (scrollContainerData.elementId == id.id) {
            if (!scrollContainerData.layoutElement) { // This can happen on the first frame before a scroll container is declared
                return .{};
            }
            return .{
                scrollPosition = *scrollContainerData.scrollPosition,
                scrollContainerDimensions = .{scrollContainerData.boundingBox.width, scrollContainerData.boundingBox.height },
                contentDimensions = scrollContainerData.contentSize,
                config = scrollContainerData.layoutElement.config.clip,
                found = true
            };
        }
    }
    return .{};
}

// Clay_GetElementId :: (idString : Clay_String) -> Clay_ElementId #foreign libclay;
Clay_GetElementId :: (idString : Clay_String) -> Clay_ElementId {
    return Clay__HashString(idString, 0);
}

// Clay_PointerOver :: (elementId : Clay_ElementId) -> bool #foreign libclay;
Clay_PointerOver :: (elementId : Clay_ElementId) -> bool { // TODO return priority for separating multiple results
    clay_context := Clay_GetCurrentContext();
    for i : 0..clay_context.pointerOverIds.length-1 {
        if (Array_Get(*clay_context.pointerOverIds, i).id == elementId.id) {
            return true;
        }
    }
    return false;
}


// Clay_UpdateScrollContainers :: (enableDragScrolling : bool, scrollDelta : Clay_Vector2, deltaTime : float) -> void #foreign libclay;
Clay_UpdateScrollContainers :: (enableDragScrolling : bool, scrollDelta : Clay_Vector2, deltaTime : float) {
    clay_context := Clay_GetCurrentContext();
    isPointerActive := enableDragScrolling && (clay_context.pointerInfo.state == .CLAY_POINTER_DATA_PRESSED || clay_context.pointerInfo.state == .CLAY_POINTER_DATA_PRESSED_THIS_FRAME);
    // Don't apply scroll events to ancestors of the inner element
    highestPriorityElementIndex :int32_t= -1;
    highestPriorityScrollData :*Clay__ScrollContainerDataInternal= CLAY__NULL;

    {
        i := 0;
        while i < clay_context.scrollContainerDatas.length {
            defer i += 1;

            scrollData := Array_Get(*clay_context.scrollContainerDatas, cast(s32)i);
            if (!scrollData.openThisFrame) {
                Array_RemoveSwapback(*clay_context.scrollContainerDatas, cast(s32)i);
                continue;
            }
            scrollData.openThisFrame = false;
            hashMapItem := Clay__GetHashMapItem(scrollData.elementId);
            // Element isn't rendered this frame but scroll offset has been retained
            if (!hashMapItem) {
                Array_RemoveSwapback(*clay_context.scrollContainerDatas, cast(s32)i);
                continue;
            }

            // Touch / click is released
            if (!isPointerActive && scrollData.pointerScrollActive) {
                xDiff :float= scrollData.scrollPosition.x - scrollData.scrollOrigin.x;
                if (xDiff < -10 || xDiff > 10) {
                    scrollData.scrollMomentum.x = (scrollData.scrollPosition.x - scrollData.scrollOrigin.x) / (scrollData.momentumTime * 25);
                }
                yDiff :float= scrollData.scrollPosition.y - scrollData.scrollOrigin.y;
                if (yDiff < -10 || yDiff > 10) {
                    scrollData.scrollMomentum.y = (scrollData.scrollPosition.y - scrollData.scrollOrigin.y) / (scrollData.momentumTime * 25);
                }
                scrollData.pointerScrollActive = false;

                scrollData.pointerOrigin = .{0,0};
                scrollData.scrollOrigin = .{0,0};
                scrollData.momentumTime = 0;
            }

            // Apply existing momentum
            scrollData.scrollPosition.x += scrollData.scrollMomentum.x;
            scrollData.scrollMomentum.x *= 0.95;
            scrollOccurred :bool= scrollDelta.x != 0 || scrollDelta.y != 0;
            if ((scrollData.scrollMomentum.x > -0.1 && scrollData.scrollMomentum.x < 0.1) || scrollOccurred) {
                scrollData.scrollMomentum.x = 0;
            }
            scrollData.scrollPosition.x = CLAY__MIN(CLAY__MAX(scrollData.scrollPosition.x, -(CLAY__MAX(scrollData.contentSize.width - scrollData.layoutElement.dimensions.width, 0))), 0);

            scrollData.scrollPosition.y += scrollData.scrollMomentum.y;
            scrollData.scrollMomentum.y *= 0.95;
            if ((scrollData.scrollMomentum.y > -0.1 && scrollData.scrollMomentum.y < 0.1) || scrollOccurred) {
                scrollData.scrollMomentum.y = 0;
            }
            scrollData.scrollPosition.y = CLAY__MIN(CLAY__MAX(scrollData.scrollPosition.y, -(CLAY__MAX(scrollData.contentSize.height - scrollData.layoutElement.dimensions.height, 0))), 0);

            for j : 0..clay_context.pointerOverIds.length-1 { // TODO n & m are small here but this being n*m gives me the creeps
                if (scrollData.layoutElement.id == Array_Get(*clay_context.pointerOverIds, j).id) {
                    highestPriorityElementIndex = j;
                    highestPriorityScrollData = scrollData;
                }
            }
        }
    }

    if (highestPriorityElementIndex > -1 && highestPriorityScrollData) {
        scrollElement := highestPriorityScrollData.layoutElement;
        clipConfig := *scrollElement.config.clip;
        canScrollVertically :bool= clipConfig.vertical && highestPriorityScrollData.contentSize.height > scrollElement.dimensions.height;
        canScrollHorizontally :bool= clipConfig.horizontal && highestPriorityScrollData.contentSize.width > scrollElement.dimensions.width;
        // Handle wheel scroll
        if (canScrollVertically) {
            highestPriorityScrollData.scrollPosition.y = highestPriorityScrollData.scrollPosition.y + scrollDelta.y * 10;
        }
        if (canScrollHorizontally) {
            highestPriorityScrollData.scrollPosition.x = highestPriorityScrollData.scrollPosition.x + scrollDelta.x * 10;
        }
        // Handle click / touch scroll
        if (isPointerActive) {
            highestPriorityScrollData.scrollMomentum = .{};
            if (!highestPriorityScrollData.pointerScrollActive) {
                highestPriorityScrollData.pointerOrigin = clay_context.pointerInfo.position;
                highestPriorityScrollData.scrollOrigin = highestPriorityScrollData.scrollPosition;
                highestPriorityScrollData.pointerScrollActive = true;
            } else {
                scrollDeltaX :float= 0;
                scrollDeltaY :float= 0;
                if (canScrollHorizontally) {
                    oldXScrollPosition :float= highestPriorityScrollData.scrollPosition.x;
                    highestPriorityScrollData.scrollPosition.x = highestPriorityScrollData.scrollOrigin.x + (clay_context.pointerInfo.position.x - highestPriorityScrollData.pointerOrigin.x);
                    highestPriorityScrollData.scrollPosition.x = CLAY__MAX(CLAY__MIN(highestPriorityScrollData.scrollPosition.x, 0), -(highestPriorityScrollData.contentSize.width - highestPriorityScrollData.boundingBox.width));
                    scrollDeltaX = highestPriorityScrollData.scrollPosition.x - oldXScrollPosition;
                }
                if (canScrollVertically) {
                    oldYScrollPosition :float= highestPriorityScrollData.scrollPosition.y;
                    highestPriorityScrollData.scrollPosition.y = highestPriorityScrollData.scrollOrigin.y + (clay_context.pointerInfo.position.y - highestPriorityScrollData.pointerOrigin.y);
                    highestPriorityScrollData.scrollPosition.y = CLAY__MAX(CLAY__MIN(highestPriorityScrollData.scrollPosition.y, 0), -(highestPriorityScrollData.contentSize.height - highestPriorityScrollData.boundingBox.height));
                    scrollDeltaY = highestPriorityScrollData.scrollPosition.y - oldYScrollPosition;
                }
                if (scrollDeltaX > -0.1 && scrollDeltaX < 0.1 && scrollDeltaY > -0.1 && scrollDeltaY < 0.1 && highestPriorityScrollData.momentumTime > 0.15) {
                    highestPriorityScrollData.momentumTime = 0;
                    highestPriorityScrollData.pointerOrigin = clay_context.pointerInfo.position;
                    highestPriorityScrollData.scrollOrigin = highestPriorityScrollData.scrollPosition;
                } else {
                     highestPriorityScrollData.momentumTime += deltaTime;
                }
            }
        }
        // Clamp any changes to scroll position to the maximum size of the contents
        if (canScrollVertically) {
            highestPriorityScrollData.scrollPosition.y = CLAY__MAX(CLAY__MIN(highestPriorityScrollData.scrollPosition.y, 0), -(highestPriorityScrollData.contentSize.height - scrollElement.dimensions.height));
        }
        if (canScrollHorizontally) {
            highestPriorityScrollData.scrollPosition.x = CLAY__MAX(CLAY__MIN(highestPriorityScrollData.scrollPosition.x, 0), -(highestPriorityScrollData.contentSize.width - scrollElement.dimensions.width));
        }
    }
}

// Clay_SetDebugModeEnabled :: (enabled : bool) -> void #foreign libclay;
Clay_SetDebugModeEnabled :: (enabled : bool) {
    clay_context := Clay_GetCurrentContext();
    clay_context.debugModeEnabled = enabled;
}

Clay_IsDebugModeEnabled :: () -> bool {
    clay_context := Clay_GetCurrentContext();
    return clay_context.debugModeEnabled;
}

Clay_SetCullingEnabled :: (enabled : bool) {
    clay_context := Clay_GetCurrentContext();
    clay_context.disableCulling = !enabled;
}

Clay_SetExternalScrollHandlingEnabled :: (enabled : bool) {
    clay_context := Clay_GetCurrentContext();
    clay_context.externalScrollHandlingEnabled = enabled;
}

Clay_GetMaxElementCount :: () -> int32_t {
    clay_context := Clay_GetCurrentContext();
    return clay_context.maxElementCount;
}

Clay_GetMaxMeasureTextCacheWordCount :: () -> int32_t {
    clay_context := Clay_GetCurrentContext();
    return clay_context.maxMeasureTextCacheWordCount;
}

Clay_ResetMeasureTextCache :: () {
    clay_context := Clay_GetCurrentContext();
    clay_context.measureTextHashMapInternal.length = 0;
    clay_context.measureTextHashMapInternalFreeList.length = 0;
    clay_context.measureTextHashMap.length = 0;
    clay_context.measuredWords.length = 0;
    clay_context.measuredWordsFreeList.length = 0;

    for i : 0..clay_context.measureTextHashMap.capacity-1 {
        clay_context.measureTextHashMap.internalArray[i] = 0;
    }
    clay_context.measureTextHashMapInternal.length = 1; // Reserve the 0 value to mean "no next element"
}


Clay_GetPointerState :: () -> Clay_PointerData {
    return Clay_GetCurrentContext().pointerInfo;
}

Clay_GetPointerOverIds :: () -> Clay_ElementIdArray {
    return Clay_GetCurrentContext().pointerOverIds;
}

MEASURE_FUNCTION_TYPE :: #type (text : Clay_StringSlice, config : *Clay_TextElementConfig, userData : *void) -> Clay_Dimensions #c_call;

__Clay__MeasureText : MEASURE_FUNCTION_TYPE = null;

// Clay_SetMeasureTextFunction :: (measureTextFunction : (text : Clay_StringSlice, config : *Clay_TextElementConfig, userData : *void) -> Clay_Dimensions #c_call, userData : *void) -> void #foreign libclay;
Clay_SetMeasureTextFunction :: (measureTextFunction : MEASURE_FUNCTION_TYPE, userData : *void) {
    clay_context := Clay_GetCurrentContext();
    __Clay__MeasureText = measureTextFunction;
    clay_context.measureTextUserData = userData;
}

// Clay_GetMeasureTextFunction :: () -> MEASURE_FUNCTION_TYPE #foreign libclay;
Clay_GetMeasureTextFunction :: () -> MEASURE_FUNCTION_TYPE {
    return __Clay__MeasureText;
}

// Clay_GetMeasureTextFunctionUserData :: () -> *void #foreign libclay;
Clay_GetMeasureTextFunctionUserData :: () -> *void {
    clay_context := Clay_GetCurrentContext();
    return clay_context.measureTextUserData;
}

#scope_file

// libclay :: #library,no_dll "libclay";