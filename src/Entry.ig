GENERIC INTERFACE Entry(KeyInt,ValueInt);

CONST
  Brand = "Entry(" & KeyInt.Brand & "," & ValueInt.Brand & ")";
  
TYPE
  T = RECORD
    Key:KeyInt.T;
    Value:ValueInt.T;
  END;

PROCEDURE Equal(a,b:T):BOOLEAN;
END Entry.

