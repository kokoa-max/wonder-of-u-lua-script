# the panel of a finished save: which buttons are stored as shown, where they are, and which wire switches them
import zipfile, sys, json
z = zipfile.ZipFile(sys.argv[1]); d = json.loads(z.read('Data')); C = [c['saveObjects'] for c in d['saveObjectContainers']]
def J(x): return json.loads(x) if isinstance(x, str) else x
W = {}; pad = next(i for i, o in enumerate(C) if o['objectId'] == 2046689600); chip = next(i for i, o in enumerate(C) if o['objectId'] == 507707712)
for i, o in enumerate(C):
    for q in J(o.get('constraints')) or []:
        m = q['mechCon']
        if m['inputID'] == 'Element shown': W.setdefault(m['inputGroup'], []).append((m['outputID'], o['objectId'], q['startObjectId'], q['endObjectId'], q['constraintName'])); last = q
o = C[pad]; e = J(next(m for m in o['saveMetaDatas'] if m['key'] == 'uicontrol_elements')['stringValue']); G = {}
for g in J(J(o['mechanicData'])[0]['mechanicSerializedInputs']):
    if g['Key'] == 'Element shown': G[g['GroupId']] = J(g['GateData'])['Value']
for x in e['Elements']:
    p = x['RectTransformData']['AnchoredPosition']; v = next(J(g['SerializedValue'])['Value'] for g in x['Inputs'] if g['Key'] == 'Element shown')
    print('%-9s shown at first %-5s (%s, %s) at %5d,%5d size %3d icon %s | wire %s' % (x['Name'], x['Show'], v, G.get(x['Id']), p['x'], p['y'], x['RectTransformData']['SizeDelta']['x'], ('custom_icon_' + x['Id']) in z.namelist(), W.get(x['Id'])))
print('chip outputs', [(g['Key'], g['DataType']) for g in J(J(C[chip]['mechanicData'])[0]['mechanicSerializedOutputs'])]); print('chip', chip, 'panel', pad, '| keys of a wire', sorted(last), last['mechCon'])
