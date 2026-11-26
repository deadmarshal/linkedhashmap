GENERIC MODULE LinkedHashMap(KeyInt,ValueInt,Entry);

IMPORT Fmt;

TYPE
  Node = BRANDED "Node(" & Entry.Brand & ")" REF RECORD
    Data:Entry.T;
    Next:Node := NIL;
  END;
  
REVEAL T = BRANDED Brand REF RECORD
  LoadFactor:LONGREAL;
  Size,MinBuckets:CARDINAL := 0;
  Buckets:REF ARRAY OF Node;
END;

PROCEDURE Create(BucketCount:CARDINAL := 16;
                 LoadFactor:LONGREAL := 0.75D0):T =
  BEGIN
    IF BucketCount < 1 THEN BucketCount := 1 END;

    RETURN NEW(T,MinBuckets := BucketCount,
               LoadFactor := LoadFactor,
               Buckets := NEW(REF ARRAY OF Node,BucketCount));
  END Create;

PROCEDURE Exists(HashMap:T;Key:KeyInt.T):BOOLEAN =
  VAR Current := HashMap.Buckets[BucketIndex(HashMap,Key)];
  BEGIN
    WHILE Current # NIL DO
      IF KeyInt.Equal(Current.Data.Key,Key) THEN RETURN TRUE END;
      Current := Current.Next
    END;
    RETURN FALSE
  END Exists;

PROCEDURE Get(HashMap:T;Key:KeyInt.T):ValueInt.T RAISES{NOT_FOUND} =
  VAR Current := HashMap.Buckets[BucketIndex(HashMap,Key)];
  BEGIN
    WHILE Current # NIL DO
      IF KeyInt.Equal(Current.Data.Key,Key) THEN
        RETURN Current.Data.Value
      END;
      Current := Current.Next
    END;
    RAISE NOT_FOUND
  END Get;
  
PROCEDURE Insert(HashMap:T;Key:KeyInt.T;Value:ValueInt.T) =
  VAR
    Idx := BucketIndex(HashMap,Key);
    Current := HashMap.Buckets[Idx];
  BEGIN
    WHILE Current # NIL DO
      IF KeyInt.Equal(Current.Data.Key,Key) THEN
        Current.Data.Value := Value;
        RETURN
      END;
      Current := Current.Next
    END;
    (* New key: unshift onto the bucket. *)
    HashMap.Buckets[Idx] := NEW(Node,
                                Data := Entry.T{Key,Value},
                                Next := HashMap.Buckets[Idx]);
    INC(HashMap.Size);
    IF NeedsResize(HashMap) THEN
      Resize(HashMap,NUMBER(HashMap.Buckets^) * 2)
    END
  END Insert;

PROCEDURE Delete(HashMap:T;Key:KeyInt.T):BOOLEAN =
  VAR
    Idx := BucketIndex(HashMap,Key);
    Prev:Node := NIL;
    Current := HashMap.Buckets[Idx];
  BEGIN
    WHILE Current # NIL DO
      IF KeyInt.Equal(Current.Data.Key,Key) THEN
        IF Prev = NIL THEN
          HashMap.Buckets[Idx] := Current.Next
        ELSE
          Prev.Next := Current.Next
        END;
        DEC(HashMap.Size);
        MaybeShrink(HashMap);
        RETURN TRUE
      END;
      Prev := Current;
      Current := Current.Next
    END;
    RETURN FALSE
  END Delete;
  
PROCEDURE Update(HashMap:T;Key:KeyInt.T;Value:ValueInt.T):BOOLEAN =
  VAR Current := HashMap.Buckets[BucketIndex(HashMap,Key)];
  BEGIN
    WHILE Current # NIL DO
      IF KeyInt.Equal(Current.Data.Key,Key) THEN
        Current.Data.Value := Value;
        RETURN TRUE
      END;
      Current := Current.Next
    END;
    RETURN FALSE
  END Update;
  
<*INLINE*>PROCEDURE Size(HashMap:T):CARDINAL =
  BEGIN
    RETURN HashMap.Size
  END Size;
  
PROCEDURE Keys(HashMap:T):REF ARRAY OF KeyInt.T =
  VAR
    Ret := NEW(REF ARRAY OF KeyInt.T,HashMap.Size);
    Pos := 0;
    Current:Node;
  BEGIN
    FOR I := FIRST(HashMap.Buckets^) TO LAST(HashMap.Buckets^) DO
      Current := HashMap.Buckets[I];
      WHILE Current # NIL DO
        Ret[Pos] := Current.Data.Key;
        INC(Pos);
        Current := Current.Next
      END
    END;
    RETURN Ret
  END Keys;
  
PROCEDURE Values(HashMap:T):REF ARRAY OF ValueInt.T =
  VAR
    Ret := NEW(REF ARRAY OF ValueInt.T,HashMap.Size);
    Pos := 0;
    Current:Node;
  BEGIN
    FOR I := FIRST(HashMap.Buckets^) TO LAST(HashMap.Buckets^) DO
      Current := HashMap.Buckets[I];
      WHILE Current # NIL DO
        Ret[Pos] := Current.Data.Value;
        INC(Pos);
        Current := Current.Next
      END
    END;
    RETURN Ret
  END Values;
  
PROCEDURE ToText(HashMap:T;
                 KtoText:KeyToTextProc;
                 VtoText:ValueToTextProc):TEXT =
  VAR
    Ret:TEXT := "{";
    First := TRUE;
    Current:Node;
  BEGIN
    FOR I := FIRST(HashMap.Buckets^) TO LAST(HashMap.Buckets^) DO
      Current := HashMap.Buckets[I];
      WHILE Current # NIL DO
        IF NOT First THEN Ret := Ret & ", " END;
        First := FALSE;
        Ret := Ret & Fmt.F("%s => %s",
                           KtoText(Current.Data.Key),
                           VtoText(Current.Data.Value));
        Current := Current.Next
      END
    END;
    RETURN Ret & "}"
  END ToText;

(* Private: *)
<*INLINE*>PROCEDURE BucketIndex(HashMap:T;Key:KeyInt.T):CARDINAL =
  BEGIN
    RETURN KeyInt.Hash(Key) MOD NUMBER(HashMap.Buckets^)
  END BucketIndex;

PROCEDURE NeedsResize(HashMap:T):BOOLEAN =
  BEGIN
    RETURN FLOAT(HashMap.Size,LONGREAL) /
    FLOAT(NUMBER(HashMap.Buckets^),LONGREAL) > HashMap.LoadFactor
  END NeedsResize;
  
PROCEDURE Resize(HashMap:T;NewBucketCount:CARDINAL) =
  VAR
    NewBuckets := NEW(REF ARRAY OF Node,NewBucketCount);
    Current,Following:Node;
    Index:CARDINAL;
  BEGIN
    FOR I := FIRST(HashMap.Buckets^) TO LAST(HashMap.Buckets^) DO
      Current := HashMap.Buckets[I];
      WHILE Current # NIL DO
        Following := Current.Next;
        Index := KeyInt.Hash(Current.Data.Key) MOD NewBucketCount;
        Current.Next := NewBuckets[Index];   (* relink the existing node *)
        NewBuckets[Index] := Current;
        Current := Following
      END
    END;
    HashMap.Buckets := NewBuckets
  END Resize;
  
PROCEDURE MaybeShrink(HashMap:T) =
  VAR
    N := NUMBER(HashMap.Buckets^);
    Half := N DIV 2;
    ShrinkBelow:LONGREAL;
  BEGIN
    IF Half < HashMap.MinBuckets THEN RETURN END;
    ShrinkBelow := HashMap.LoadFactor / 4.0D0;
    IF FLOAT(HashMap.Size,LONGREAL) /
      FLOAT(N,LONGREAL) < ShrinkBelow THEN
      Resize(HashMap,Half)
    END
  END MaybeShrink;
  
BEGIN
END LinkedHashMap.

