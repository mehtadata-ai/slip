#!/usr/bin/env python3
"""Adds the map picker to the interface. Optional: the maps work without it.
Usage: python3 integrate_maps.py <project folder>        checks only
       python3 integrate_maps.py <project folder> --write
Edits UI/SettingsStore.swift, UI/SpotSelect.swift and Slip.swift. It stops without writing if any line has changed."""
import sys,os
root,write=sys.argv[1],"--write" in sys.argv
edits={
"UI/SettingsStore.swift":[
 ('static let shown=pages.filter{$0.name != "Board"}','static let shown=pages.filter{$0.name != "Board" && $0.name != "Maps"}'),
 ('        Page(name:"Access",','''        Page(name:"Maps",demo:.world,items:[
            Setting(key:"parkMap",label:"Park map",help:"Same course, different place.",control:.choice(["The Slipway","Cold Store","Ninth & Canal"]),initial:0),
            Setting(key:"streetMap",label:"Street map",help:"Same ledges, different place.",control:.choice(["Tideworks Quay","Ninth & Canal"]),initial:0)]),
        Page(name:"Access",''')],
"Slip.swift":[
 ('        case "window":\n','''        case "parkMap":world.parkVenue=[.slipway,.coldstore,.downtown][min(2,Int(v))]
        case "streetMap":world.streetVenue=v>0.5 ? .downtown:.quay
        case "window":\n''')],
"UI/SpotSelect.swift":[
 ('detail:"Night is the hardest to read"),KerbItem(id:"back"','detail:"Night is the hardest to read"),KerbItem(id:"map",title:"Map",line:"Change the place",detail:"The course stays the same"),KerbItem(id:"back"'),
 ('                case "back":self.onClose()\n','''                case "map":
                    let k=self.spot==0 ? "parkMap":"streetMap",n=self.spot==0 ? 3:2
                    Settings.set(k,Double((Int(Settings.value(k))+1)%n));self.draw();self.onTap()
                case "back":self.onClose()\n'''),
 ('name.set(spot==0 ? "TIDEWORKS SKATEPARK":"TIDEWORKS STREET"','name.set(place.uppercased()'),
 ('    private func draw(){\n        name.set','''    private var place:String {
        spot==0 ? ["The Slipway","Cold Store","Ninth & Canal"][min(2,Int(Settings.value("parkMap")))]:["Tideworks Quay","Ninth & Canal"][min(1,Int(Settings.value("streetMap")))]
    }
    private func draw(){
        menu.retitle("map","Map: "+place)
        name.set'''),
],
}
out={}
for f,pairs in edits.items():
    p=os.path.join(root,f);s=open(p).read()
    if 'case "parkMap":' in s or 'key:"parkMap"' in s: sys.exit(f"{f}: already integrated")
    # draw() exists twice in SpotSelect.swift, so each edit must match exactly once.
    for a,b in pairs:
        if a=='    private func draw(){\n        name.set': a='    private func draw(){\n        name.set(';b=b+'('
        if s.count(a)!=1: sys.exit(f"{f}: expected one match, found {s.count(a)}: {a[:70]!r}")
        s=s.replace(a,b)
    out[p]=s
for p,s in out.items():
    if write: open(p,"w").write(s)
print("Integrated" if write else "All edits match")
