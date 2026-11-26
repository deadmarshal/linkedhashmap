GENERIC MODULE Entry(KeyInt);

PROCEDURE Equal(a,b:T):BOOLEAN =
  BEGIN
    RETURN KeyInt.Equal(a.Key,b.Key)
  END Equal;
  
BEGIN
END Entry.

