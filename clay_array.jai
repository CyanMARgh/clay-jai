Clay_Array :: struct(typeName : Type) {
    capacity : int32_t;
    length : int32_t;
    internalArray : *typeName;
}

Clay_ArraySlice :: struct(typeName : Type) {
    length : int32_t;
    internalArray : *typeName;    
}

Default_Wrapper :: struct(T : Type) {
    value : struct { value : T; } : .{};
}
DEFAULT_PTR :: ($T : Type) -> *T {
    return *Default_Wrapper(T).value.value;
}

Clay__Array_RangeCheck :: (index : int32_t, length : int32_t) -> bool {
    if (index < length && index >= 0) {
        return true;
    }
    clay_context := Clay_GetCurrentContext();
    assert(false, "% / %\n", index, length);
    clay_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
        errorType = .CLAY_ERROR_TYPE_INTERNAL_ERROR,
        errorText = CLAY_STRING("Clay attempted to make an out of bounds array access. This is an internal error and is likely a bug."),
        userData = clay_context.errorHandler.userData
    });
    return false;
}

Clay__Array_AddCapacityCheck :: (length : int32_t, capacity : int32_t) -> bool {
    if (length < capacity) {
        return true;
    }
    clay_context := Clay_GetCurrentContext();
    clay_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
        errorType = .CLAY_ERROR_TYPE_INTERNAL_ERROR,
        errorText = CLAY_STRING("Clay attempted to make an out of bounds array access. This is an internal error and is likely a bug."),
        userData = clay_context.errorHandler.userData
    });
    return false;
}

Array_Set :: (array : *Clay_Array($typeName), index : int32_t, value : typeName) -> *typeName {
    if (Clay__Array_RangeCheck(index, array.capacity)) {
        array.internalArray[index] = value;
        array.length = ifx index < array.length then array.length else index + 1;
        return *array.internalArray[index];
    }
    return NULL;
}

Array_Set_DontTouchLength :: (array : *Clay_Array($typeName), index : int32_t, value : typeName) -> *typeName {
    if (Clay__Array_RangeCheck(index, array.capacity)) {
        array.internalArray[index] = value;
        return *array.internalArray[index];
    }
    return NULL;
}

Array_Get :: (array : *Clay_Array($typeName), index : int32_t) -> *typeName {
    return ifx Clay__Array_RangeCheck(index, array.length) then *array.internalArray[index] else DEFAULT_PTR(typeName);
}
Array_Slice_Get :: (slice : *Clay_ArraySlice($typeName), index : int32_t) -> *typeName {
    return ifx Clay__Array_RangeCheck(index, slice.length) then *slice.internalArray[index] else DEFAULT_PTR(typeName);
}


Array_GetValue :: (array : *Clay_Array($typeName), index : int32_t) -> typeName {
    default : typeName;
    return ifx Clay__Array_RangeCheck(index, array.length) then array.internalArray[index] else default;
}

Array_GetCheckCapacity :: (array : *Clay_Array($typeName), index : int32_t) -> *typeName {
    return ifx Clay__Array_RangeCheck(index, array.capacity) then *array.internalArray[index] else DEFAULT_PTR(typeName);
}

Array_Add :: (array : *Clay_Array($typeName), item : typeName) -> *typeName {
    if Clay__Array_AddCapacityCheck(array.length, array.capacity) {
        array.internalArray[array.length] = item;
        array.length += 1;
        return *array.internalArray[array.length - 1];
    }
    return DEFAULT_PTR(typeName);
}

array_add :: Array_Add;

Array_RemoveSwapback :: (array : *Clay_Array($typeName), index : int32_t) -> typeName {
    if (Clay__Array_RangeCheck(index, array.length)) {
        array.length -= 1;
        removed := array.internalArray[index];
        array.internalArray[index] = array.internalArray[array.length];
        return removed;
    }
    default : typeName;
    return default;
}

Clay__Array_Allocate_Arena :: (capacity : int32_t, itemSize : uint32_t, arena : *Clay_Arena) -> *void {
    current_context := Clay_GetCurrentContext();
    totalSizeBytes :size_t= cast(size_t)capacity * itemSize;

    nextAllocOffset :uintptr_t= arena.nextAllocation + ((64 - (arena.nextAllocation % 64)) & 63);
    // print("[1] (%x%) % -> % / %\n", capacity, itemSize, nextAllocOffset, nextAllocOffset + totalSizeBytes, arena.capacity);
    if (nextAllocOffset + totalSizeBytes <= arena.capacity) {
        arena.nextAllocation = nextAllocOffset + totalSizeBytes;
        return cast(*void)(cast(uintptr_t)arena.memory + cast(uintptr_t)nextAllocOffset);
    } else {
        current_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
            errorType = .CLAY_ERROR_TYPE_ARENA_CAPACITY_EXCEEDED,
            errorText = CLAY_STRING("Clay attempted to allocate memory in its arena, but ran out of capacity. Try increasing the capacity of the arena passed to Clay_Initialize()"),
            userData = current_context.errorHandler.userData
        });
    }
    return CLAY__NULL;
}

Clay__WarningArray_Allocate_Arena :: (capacity : int32_t, arena : *Clay_Arena) -> Clay__WarningArray {
    current_context := Clay_GetCurrentContext();
    totalSizeBytes :size_t= cast(size_t)capacity * size_of(Clay_String);
    nextAllocOffset :uintptr_t= arena.nextAllocation + (64 - (arena.nextAllocation % 64));

    array :Clay__WarningArray= .{capacity = capacity, length = 0};
    if (nextAllocOffset + totalSizeBytes <= arena.capacity) {
        array.internalArray = cast(*Clay__Warning)(cast(uintptr_t)arena.memory + cast(uintptr_t)nextAllocOffset);
        arena.nextAllocation = nextAllocOffset + totalSizeBytes;
    } else {
        current_context.errorHandler.errorHandlerFunction(Clay_ErrorData.{
            errorType = .CLAY_ERROR_TYPE_ARENA_CAPACITY_EXCEEDED,
            errorText = CLAY_STRING("Clay attempted to allocate memory in its arena, but ran out of capacity. Try increasing the capacity of the arena passed to Clay_Initialize()"),
            userData = current_context.errorHandler.userData
        });
    }
    return array;
}

Clay__Context_Allocate_Arena :: (arena : *Clay_Arena) -> *Clay_Context {
    totalSizeBytes :size_t= size_of(Clay_Context);
    if (totalSizeBytes > arena.capacity) {
        return NULL;
    }
    arena.nextAllocation += totalSizeBytes;
    return cast(*Clay_Context)(arena.memory);
}

Allocate_Arena :: (capacity : int32_t, $typeName : Type, arena : *Clay_Arena) -> Clay_Array(typeName) {
    // print("allocating array: % x %\n", typeName, capacity);
    return .{
        capacity = capacity,
        length = 0,
        internalArray = Clay__Array_Allocate_Arena(capacity, size_of(typeName), arena)
    };
}

to_jai_array :: (using in : Clay_Array($T)) -> []T {
    return .{count = length, data = internalArray};
}

Clay_RenderCommandArray :: Clay_Array(Clay_RenderCommand);
Clay__int32_tArray :: Clay_Array(int32_t);
Clay__charArray :: Clay_Array(char);
Clay__boolArray :: Clay_Array(bool);
Clay__WrappedTextLineArray :: Clay_Array(Clay__WrappedTextLine);
Clay__WarningArray :: Clay_Array(Clay__Warning);
Clay__TransitionDataInternalArray :: Clay_Array(Clay__TransitionDataInternal);
Clay__StringArray :: Clay_Array(Clay_String);
Clay__ScrollContainerDataInternalArray :: Clay_Array(Clay__ScrollContainerDataInternal);
Clay__MeasuredWordArray :: Clay_Array(Clay__MeasuredWord);
Clay__MeasureTextCacheItemArray :: Clay_Array(Clay__MeasureTextCacheItem);
Clay__LayoutElementTreeRootArray :: Clay_Array(Clay__LayoutElementTreeRoot);
Clay__LayoutElementTreeNodeArray :: Clay_Array(Clay__LayoutElementTreeNode);
Clay__LayoutElementHashMapItemArray :: Clay_Array(Clay_LayoutElementHashMapItem);
Clay_LayoutElementArray :: Clay_Array(Clay_LayoutElement);
Clay_ElementIdArray :: Clay_Array(Clay_ElementId);



Clay__WrappedTextLineArraySlice :: Clay_ArraySlice(Clay__WrappedTextLine);
