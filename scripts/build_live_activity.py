#!/usr/bin/env python3
"""Build a compact ActivityKit widget with the installed Swift SDK.

--mode required (default) fails the build if the widget cannot be compiled.
--mode auto degrades to the host-only bridge: the App keeps working with live
activities reported unavailable instead of shipping a broken extension.
"""
import argparse, pathlib, plistlib, subprocess, shutil, traceback
p=argparse.ArgumentParser();p.add_argument('--app',type=pathlib.Path,required=True);p.add_argument('--simulator',action='store_true');p.add_argument('--build',required=True);p.add_argument('--version',required=True);p.add_argument('--identity',default='-');p.add_argument('--bundle-id',default='com.xuegao.theosmobilecompiler.activity');p.add_argument('--profile',type=pathlib.Path);p.add_argument('--entitlements',type=pathlib.Path)
p.add_argument('--mode',choices=['required','auto'],default='required')
a=p.parse_args()
root=pathlib.Path(__file__).resolve().parents[1];app=a.app


def remove_optional_bundle(path):
    if not path.exists():
        return
    if path.is_dir() and not path.is_symlink():
        shutil.rmtree(path)
    else:
        path.unlink()


def build():
    sdkname='iphonesimulator' if a.simulator else 'iphoneos'
    sdk=subprocess.check_output(['xcrun','--sdk',sdkname,'--show-sdk-path'],text=True).strip()
    arch='x86_64' if a.simulator else 'arm64'
    # Each extension needs its own deployment floor; a multitarget build also
    # stops the linker from baking in symbols newer than the runtime.
    floor='16.2' if a.simulator else '15.0'
    target=arch+'-apple-ios'+floor+('-simulator' if a.simulator else '')
    variants=['-target-variant',arch+'-apple-ios16.2'+('-simulator' if a.simulator else '')] if floor!='16.2' else []
    framework=app/'Frameworks/TFTaskActivity.framework';framework.mkdir(parents=True,exist_ok=True)
    modules=framework/'Modules/TFTaskActivity.swiftmodule';modules.mkdir(parents=True,exist_ok=True)
    (framework/'Info.plist').write_bytes(plistlib.dumps({'CFBundleExecutable':'TFTaskActivity','CFBundleIdentifier':'com.xuegao.tweakforge.activity.framework','CFBundleName':'TFTaskActivity','CFBundlePackageType':'FMWK','CFBundleVersion':a.build,'CFBundleShortVersionString':a.version,'MinimumOSVersion':floor}))
    base=['xcrun','--sdk',sdkname,'swiftc','-swift-version','5','-O','-target',target,*variants,'-sdk',sdk]
    subprocess.run(base+['-emit-library','-emit-module','-module-name','TFTaskActivity','-emit-module-path',str(modules/(arch+'.swiftmodule')),'-Xlinker','-install_name','-Xlinker','@rpath/TFTaskActivity.framework/TFTaskActivity','-o',str(framework/'TFTaskActivity'),str(root/'App/AI/LiveActivity/TFTaskActivity.swift')],check=True)
    widget=app/'PlugIns/TweakForgeActivity.appex';widget.mkdir(parents=True,exist_ok=True)
    (widget/'Info.plist').write_bytes(plistlib.dumps({'CFBundleExecutable':'TweakForgeActivity','CFBundleIdentifier':a.bundle_id,'CFBundleName':'TweakForgeActivity','CFBundleDisplayName':'Dylix AI','CFBundlePackageType':'XPC!','CFBundleVersion':a.build,'CFBundleShortVersionString':a.version,'MinimumOSVersion':'16.2','UIDeviceFamily':[1,2],'NSExtension':{'NSExtensionPointIdentifier':'com.apple.widgetkit-extension'}}))
    subprocess.run(base+['-application-extension','-Xlinker','-e','-Xlinker','_NSExtensionMain','-parse-as-library','-module-name','TFActivityWidget','-F',str(app/'Frameworks'),'-framework','TFTaskActivity','-Xlinker','-rpath','-Xlinker','@executable_path/../../Frameworks','-o',str(widget/'TweakForgeActivity'),str(root/'LiveActivityExtension/TFActivityWidget.swift')],check=True)
    # Bundle Swift back-deployment support libraries used by the framework/widget.
    subprocess.run(['xcrun','swift-stdlib-tool','--copy','--scan-executable',str(framework/'TFTaskActivity'),'--scan-executable',str(widget/'TweakForgeActivity'),'--platform',sdkname,'--destination',str(app/'Frameworks')],check=True)
    for lib in (app/'Frameworks').glob('libswift*.dylib'):subprocess.run(['codesign','--force','--sign',a.identity,str(lib)],check=True)
    if a.profile:shutil.copy2(a.profile,widget/'embedded.mobileprovision')
    for bundle in [framework,widget]:subprocess.run(['codesign','--force','--sign',a.identity,*(['--entitlements',str(a.entitlements)] if bundle==widget and a.entitlements else []),str(bundle)],check=True)


try:
    build()
except (subprocess.CalledProcessError, FileNotFoundError, OSError):
    if a.mode!='auto':
        raise
    traceback.print_exc()
    remove_optional_bundle(app/'PlugIns/TweakForgeActivity.appex')
    remove_optional_bundle(app/'Frameworks/TFTaskActivity.framework')
    for lib in (app/'Frameworks').glob('libswift*.dylib'):
        lib.unlink()
    print('Live Activity widget could not be compiled; shipping the App without live activities.',flush=True)