import json,datetime
from pathlib import Path
R=Path(__file__).resolve().parents[1];B=R/'models/star-temple';O=B/'inspection/finish-v001'
v=json.loads((O/'verification.json').read_text());assert v['passed'];e=json.loads((O/'exports.json').read_text());now=datetime.datetime.now(datetime.timezone.utc).isoformat()
for p in e['parts']:
 if p['slug']=='hull':continue
 path=B/'components'/p['slug']/'manifest.json';m=json.loads(path.read_text(encoding='utf-8-sig'))
 m['best_version']=p['version'];m['status']='verified';m['reference_finish']={'date':now,'working':p['working'],'export':p['export'],'assembly':e['assembly'],'tris':p['audit']['tris'],'verification':str(O/'verification.json'),'report':str(R/'docs/star-temple-finish-v001.md'),'credits':0}
 if 'delivery' in m and 'delivery_before_reference_finish' not in m:m['delivery_before_reference_finish']=m['delivery']
 m['delivery']=dict(m['reference_finish'])
 path.write_text(json.dumps(m,ensure_ascii=False,indent=2),encoding='utf-8')
s=R/'models/star-temple/assembly-spec.json';d=json.loads(s.read_text());d['latest_verified_assembly']=e['assembly'];d['latest_verified_assembly_tris']=v['assembly_tris'];d['reference_finish_verification']=str(O/'verification.json');d['engine_mount_refinement']=e['engine_mounts'];s.write_text(json.dumps(d,ensure_ascii=False,indent=2),encoding='utf-8')
report='''# 群星圣殿配色与下缘修整

2026-11-05。本轮新增 Studio credits 为 0。

整舰选用 v012。船体 v04 为 3,042 tris，花园 v003 为 1,936 tris，主殿 v006 为 4,388 tris，引擎 v003 为 492×6，合计 12,318 tris。

## 修整内容

参照整体设定、船体和花园分件图，将白色装甲统一为偏暖象牙白，下腹换成灰银，甲板改为低饱和灰绿，主殿和植被加深为森林绿。原有纹理的分区和中尺度细节随颜色映射保留。

重新构造船体 Z 0.135 以下和花园 Z 0.081 以下的下壳过渡。使用沿轮廓连续分布的六层截面，替换碎鼓包和零散底部肋条。弧长滤波对船体接缝轮廓的最大移动约 0.00621，花园约 0.000966。四处已定位的船体侧缘小开口也完成局部补片。最终四类单件均为零开边、零非流形边和零零面积面。

这次主动简化了下腹机械凸起与花园底部肋条。当前下腹比原画更简洁，尚有生成模型上部侧框和建筑的局部起伏。原画里的精细机械结构和金色饰条仍有简化。

旧 UV 对应的图像一起映射到图集上部 75%，新下壳使用下部 25% 的独立条带，输出仍为 2K。新增下壳采用连续灰银分区和少量板缝。工作文件 packed 图片和便携 GLB 均已写出。

六个引擎保持一份共享网格，逐件从下方射线测量新下壳表面，将安装背面嵌入约 0.002 个归一化单位。各件实际高度修正见 exports.json。

## 文件

- 整舰 `models/star-temple/blender/star-temple-assembly-wip-v012.blend`
- 船体 `models/star-temple/blender/star-temple-hull-working-v04.blend` 及 `exports/star-temple-hull-v04.glb`
- 花园 `models/star-temple/components/garden/blender/star-temple-garden-working-v003.blend` 及对应 exports GLB
- 主殿 `models/star-temple/components/palace/blender/star-temple-palace-working-v006.blend` 及对应 exports GLB
- 引擎 `models/star-temple/components/engine/blender/star-temple-engine-working-v003.blend` 及对应 exports GLB
- 新纹理 `models/star-temple/inspection/finish-v001/textures/`

## 验证和预览

独立 Blender 作业重开四类单件，逐件导入 GLB，检查实际 tris、尺寸、UV、packed 2K 图片与嵌入依赖。零开边、零非流形、零绕序不一致、零孤立几何和零面积面均通过。GLB 尺寸误差小于 1e-6。装配检查九个网格对象、六引擎共享源网格，除有意嵌入船体外，其余部件无三角面交叉。详细实测和文件 SHA-256 见 `inspection/finish-v001/verification.json`。

对照同机位预览可查看 `components/garden/inspection/v002/verified-assembly-upper.png` 与 `inspection/finish-v001/verified-upper.png`。下缘几何对照可查看 `finish-v001/hull-before-side.png` 与 `finish-v001/shape-trial/hull-side.png`。最终侧面和底面是 `verified-side.png` 与 `verified-bottom.png`。

船体源 v02 的 SHA-256 仍为 d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c。Civ6 资产转换和实机验证留在后续阶段。
'''
(R/'docs/star-temple-finish-v001.md').write_text(report,encoding='utf-8')
notice='**2026-11-05 配色与底座修整已验证**。当前整舰 v012 为 12,318 tris。船体 v04 3,042，花园 v003 1,936，主殿 v006 4,388，引擎 v003 492×6。本轮 0 credits，详见 [修整报告](star-temple-finish-v001.md)。此条优先于下文旧版本记录。\n\n'
for name in ('model-specs.md','handoff-star-temple-modeling.md'):
 p=R/'docs'/name;text=p.read_text(encoding='utf-8');first,rest=text.split('\n',1)
 if notice not in text:p.write_text(first+'\n\n'+notice+rest.lstrip('\n'),encoding='utf-8')
print('FINISH_RECORDS_UPDATED',v['assembly_tris'])
