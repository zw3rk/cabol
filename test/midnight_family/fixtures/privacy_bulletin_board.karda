imports:`MidnightV1;

status:MidnightV1.ledgerBoolean[`status;0b];
message:MidnightV1.ledgerBytes64[`message;MidnightV1.zeroBytes64[]];
author:MidnightV1.ledgerBytes32[`author;MidnightV1.zeroBytes32[]];

boardPk:MidnightV1.bytes10["bboard:pk:"];
blankMessage:MidnightV1.zeroBytes64[];
emptyAuthor:MidnightV1.zeroBytes32[];

getWitness:MidnightV1.witnessCallback32[];

post:{[statusNow;proposed]
  require["BB-POST-001";statusNow=0b];
  secret:MidnightV1.fetchWitness[`getWitness];
  key:MidnightV1.persistentHash[`boardPk;`secret];
  w1:MidnightV1.disclosedWrite[`status;1b];
  w2:MidnightV1.disclosedWrite[`message;proposed];
  w3:MidnightV1.disclosedWrite[`author;key];
  MidnightV1.seq3[w1;w2;w3]
};

clear:{[statusNow;stored]
  require["BB-CLEAR-001";statusNow=1b];
  secret:MidnightV1.fetchWitness[`getWitness];
  key:MidnightV1.persistentHash[`boardPk;`secret];
  require["BB-AUTH-001";key=stored];
  w1:MidnightV1.disclosedWrite[`status;0b];
  w2:MidnightV1.disclosedWrite[`message;`blankMessage];
  w3:MidnightV1.disclosedWrite[`author;`emptyAuthor];
  MidnightV1.seq3[w1;w2;w3]
};

postEntry:MidnightV1.entry[`post;post;MidnightV1.params[MidnightV1.ledgerParam[`statusNow;`status];MidnightV1.publicBytes64[`proposed]]];
clearEntry:MidnightV1.entry[`clear;clear;MidnightV1.params[MidnightV1.ledgerParam[`statusNow;`status];MidnightV1.ledgerParam[`stored;`author]]];
MidnightV1.export[`post;postEntry];
MidnightV1.export[`clear;clearEntry];
