"""The game's Damage Sensor (item 276): the library has no template for it, so it is described here in the game's own save
format: inputs activation, reset, entity (the block it watches); outputs entity, activation, reset, damage and hits (both
running totals). sensor(session, x, y) adds one, switched on, and returns its place in the save."""
import copy, json
from melon_lua.melsave_builder import _load_item_template
BIG = 3.40282347e+38
def _num(key, lo, hi, box=False, v=0.0):
    return {"Key": key, "DataType": 2, "DataName": key, "CanBeEdit": True, "GateData": json.dumps({"Value": v, "Default": 0.0, "Min": lo, "Max": hi, "IsCheckbox": box}),
            "GroupId": None, "Group": 0, "GroupName": None}
_ENT = {"Key": "entity", "DataType": 1, "DataName": "entity", "CanBeEdit": True, "GateData": None, "GroupId": None, "Group": 0, "GroupName": None}
def template():
    t = copy.deepcopy(_load_item_template(262))                 # (a device of the same kind: only its gates and its number differ)
    m = {"activationInput": 1.0, "floatParameters": [1.0, 0.0],
         "mechanicSerializedInputs": json.dumps([_num("activation", -BIG, BIG, v=1.0), _num("reset", 0.0, 1.0, True), _ENT]),
         "mechanicSerializedOutputs": json.dumps([_ENT, _num("activation", -BIG, BIG), _num("reset", 0.0, 1.0, True), _num("damage", 0.0, BIG), _num("hits", 0.0, BIG)])}
    t["objectId"] = 276
    t["mechanicData"] = json.dumps([m]) if isinstance(t.get("mechanicData"), str) else [m]
    t["addData"] = [{"type": "Melon.Human.DamageSource", "fieldName": "DamageSource", "fieldData": "All"}]
    t["constraints"], t["saveMetaDatas"] = [], []
    return t
# how the working saves store it
STORED = {"layer": 0, "collisionState": "None", "freezed": True, "gravity": True, "isVisible": False, "hasInvisible": True,
          "notBreakable": True, "prohibitDrag": True, "prohibitBrokeByWater": True}
def sensor(s, x, y): return s.add_item(276, x=x, y=y, template=template())
