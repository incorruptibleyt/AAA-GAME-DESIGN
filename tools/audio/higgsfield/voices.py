# Build 989: the line list and voices sent to ElevenLabs v4 (through Higgsfield) for every hero line,
# the boss taunts and the announcer. jobs.json = file name, voice, text. voices_finish.sh trims and levels them.
import json,re
V={"Pixie":"0178ef57-ada4-43d9-992b-8d9221045bb4","Imogen":"3811e986-0891-47cf-a1f5-78a1d62a547a","Alistair":"d9d5c263-f84e-4752-97b5-3750fcc6fd2f",
"Knox":"195e386a-cb61-5c1b-a53b-0e2f0669c408","Desmond":"563f728c-e249-5a85-97ab-8461e8c09da6","Vlad":"e5666b9c-99a2-4fac-8b4e-abee078b186d",
"Caspian":"ef70cc83-3015-4bad-9359-0ea968c43ec0","Orion":"ed69c516-92d2-4b30-a967-617737a342e5","Vesper":"c3204739-4084-41a3-9dc5-c805b307ec18",
"Gideon":"1ad38ba4-9cc4-4f2f-9fde-b0fefdf67ae5","Sterling":"dc382508-c8bd-443c-8cb2-46e57b8d2e6f","Barrett":"d603a8cd-3fe1-55e0-9245-617a2589131e",
"Julian":"95429266-c0ac-4137-a209-63b8812b0f23","Brooks":"c2acff45-84b2-4974-892d-89fa2d4e5598","Bob":"ca12fd00-218c-5198-b10c-7d36e768c12c",
"Onyx":"8911390e-4b59-459b-ba84-19010917e1df","Grady":"e2a2d2e6-9ed2-59cd-82af-feaa27f8a678"}
B=[("king","Vlad",["[menacing] You woke the King. Now kneel.","[menacing] My crypt. My bones. My crown."]),
("lich","Caspian",["[whispering] Your warmth ends here.","[coldly] Freeze, little light."]),
("colossus","Orion",["[roaring] BURN!","[growling] Ash. All of you. Ash."]),
("spore","Vesper",["[softly] Breathe deep, little one.","[whispering] Rot and bloom. Rot and bloom."]),
("pharaoh","Gideon",["[booming] Who dares wake the Pharaoh?","[menacing] The sands remember you."]),
("tide","Sterling",["[menacing] The tide takes everything.","[slowly] Down you go. Into the deep."]),
("tyrant","Barrett",["[shouting] SHATTER!","[proudly] Every crystal here is mine."]),
("archivist","Julian",["[coldly] Your story ends on this page.","[whispering] Silence in my library."]),
("forge","Brooks",["[growling] Into the fire. Onto the anvil.","[menacing] I forge bones into blades."]),
("star","Vlad",["[slowly] I have eaten stars. You are nothing.","[whispering] The dark is hungry."]),
("dragon","Orion",["[menacing] Nine links. Nine lives. None for you.","[growling] Light your lanterns. I will eat them all."]),
("glutton","Bob",["[excited] Dinner has arrived!","[shouting] More! MORE! I'm still hungry!"]),
("krampus","Gideon",["[laughing] Naughty. Very naughty.","[growling] Into the sack with you!"]),
("queen","Onyx",["[menacing] The moon is red tonight.","[coldly] Kneel before the Blood Moon."])]
A=[("vo_prepare","Grady",["Prepare yourself!"]),("vo_win","Grady",["[triumphant] Victory!"]),("vo_lose","Grady",["[grimly] Defeated."]),("vo_combo","Grady",["[excited] Combo!"])]
V["Callum"]="858499d9-fef5-40e1-bc29-b4dc661dc283"
H={"rogue":"Pixie","mage":"Imogen","knight":"Alistair","barbarian":"Barrett","warden":"Callum"}
src=open('/home/user/AAA-GAME-DESIGN/scripts/heroes.gd').read()
jobs=[]
for b,v,ls in B:
  for i,l in enumerate(ls): jobs.append((f"taunt_{b}_{i}",v,l))
for n,v,ls in A:
  for i,l in enumerate(ls): jobs.append((f"{n}_{i}",v,l))
for hid,v in H.items():
  blk=src[src.index('"id": "%s"'%hid):]; blk=blk[:blk.index('"emote"')]
  for kind in ["pick","hello","win"]:
    arr=re.search(r'"%s": \[(.*?)\]'%kind,blk).group(1)
    lines=re.findall(r'"((?:[^"\\]|\\.)*)"',arr)
    for i,l in enumerate(lines):
      t=l
      if hid=="barbarian" and (l.isupper() or "!" in l): t="[shouting] "+l
      jobs.append((f"{hid}_{kind}_{i}",v,t))
json.dump(jobs,open('jobs.json','w'),indent=0)
print(len(jobs))
for k in range(0,len(jobs),12):
  reqs=[{"index":k+j,"params":{"model":"elevenlabs_v4","prompt":t,"use_case":"character","dialogue":[{"text":t,"voice_type":"preset","voice_id":V[v]}]}} for j,(n,v,t) in enumerate(jobs[k:k+12])]
  json.dump(reqs,open(f'b{k//12}.json','w'))
