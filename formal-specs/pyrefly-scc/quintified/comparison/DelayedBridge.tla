---- MODULE RawDynamicGraph ----
EXTENDS Naturals, FiniteSets

Nodes == {"A", "B", "X"}
StepCount == 4
First == {<<"A", "B">>, <<"B", "A">>, <<"X", "B">>, <<"X", "X">>}
Full == First \cup {<<"A", "X">>}
Adj(edges) == [n \in Nodes |-> {m \in Nodes : <<n, m>> \in edges}]
FullGraph == Adj(Full)
DynamicSteps == <<Adj(First), Adj(First), Adj(First), Adj(Full)>>
====
