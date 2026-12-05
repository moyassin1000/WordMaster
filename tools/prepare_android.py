from pathlib import Path
import shutil
import xml.etree.ElementTree as ET

base=Path('android/app/src/main')
shutil.copytree('android_extra',base,dirs_exist_ok=True)
p=base/'AndroidManifest.xml'
ns='http://schemas.android.com/apk/res/android'
ET.register_namespace('android',ns)
def at(k):return '{'+ns+'}'+k
tree=ET.parse(p)
root=tree.getroot()
for perm in ('INTERNET','POST_NOTIFICATIONS','RECEIVE_BOOT_COMPLETED'):
    name='android.permission.'+perm
    if not any(x.get(at('name'))==name for x in root.findall('uses-permission')):
        root.insert(0,ET.Element('uses-permission',{at('name'):name}))
app=root.find('application')
app.set(at('label'),'WordMaster')
app.set(at('icon'),'@drawable/wm_logo')
app.set(at('roundIcon'),'@drawable/wm_logo')
ET.SubElement(app,'meta-data',{at('name'):'com.google.android.gms.ads.APPLICATION_ID',at('value'):'ca-app-pub-3940256099942544~3347511713'})
activity=app.find('activity')
f=ET.SubElement(activity,'intent-filter')
ET.SubElement(f,'action',{at('name'):'android.intent.action.VIEW'})
for cat in ('DEFAULT','BROWSABLE'):ET.SubElement(f,'category',{at('name'):'android.intent.category.'+cat})
ET.SubElement(f,'data',{at('scheme'):'com.moyassin1000.wordmaster',at('host'):'login-callback'})
q=root.find('queries')
if q is None:q=ET.SubElement(root,'queries')
i=ET.SubElement(q,'intent')
ET.SubElement(i,'action',{at('name'):'android.intent.action.TTS_SERVICE'})
r=ET.SubElement(app,'receiver',{at('name'):'.PracticeReminder',at('exported'):'false'})
f=ET.SubElement(r,'intent-filter')
for action in ('BOOT_COMPLETED','TIMEZONE_CHANGED','TIME_SET'):ET.SubElement(f,'action',{at('name'):'android.intent.action.'+action})
r=ET.SubElement(app,'receiver',{at('name'):'.WordWidget',at('exported'):'true'})
f=ET.SubElement(r,'intent-filter')
ET.SubElement(f,'action',{at('name'):'android.appwidget.action.APPWIDGET_UPDATE'})
ET.SubElement(r,'meta-data',{at('name'):'android.appwidget.provider',at('resource'):'@xml/wm_widget_info'})
tree.write(p,encoding='utf-8',xml_declaration=True)

gradle=Path('android/app/build.gradle.kts')
if gradle.exists():
    with gradle.open('a') as f:
        f.write('\n dependencies {\n implementation("com.google.mlkit:translate:17.0.3")\n implementation("com.google.mlkit:text-recognition:16.0.1")\n }\n')
else:
    gradle=Path('android/app/build.gradle')
    with gradle.open('a') as f:
        f.write("\n dependencies {\n implementation 'com.google.mlkit:translate:17.0.3'\n implementation 'com.google.mlkit:text-recognition:16.0.1'\n }\n")
