"""Temporary runtime-only metadata logging; no protocol/network behavior changes or credentials."""
import bpy,json,asyncio,time
from pathlib import Path
from Tripo3d_Blender_Bridge.core.task import task_manager
OUT=Path(__file__).resolve().parents[1] / 'models/star-temple/inspection/bridge-diagnostics'
OUT.mkdir(parents=True,exist_ok=True)
s=task_manager.ws_server
assert s and s._server
def record(data):
    data['utc_epoch']=time.time()
    with (OUT/'connections.jsonl').open('a',encoding='utf-8') as f:f.write(json.dumps(data,ensure_ascii=False)+'\n')
def meta(ws):
    headers=getattr(ws,'request_headers',{})
    return {'connection':str(id(ws)),'origin':headers.get('Origin'),'user_agent':headers.get('User-Agent'),'extensions':headers.get('Sec-WebSocket-Extensions'),'local':getattr(ws,'local_address',None),'remote':getattr(ws,'remote_address',None)}
if not hasattr(s,'_diagnostic_original_handshake'):
    original=s._handlers['handshake'];s._diagnostic_original_handshake=original
    async def wrapped(ws,event):
        record({'event':'handshake',**meta(ws),'client':event.get('payload',{}).get('clientName'),'protocol':event.get('payload',{}).get('protocolVersion')})
        await original(ws,event)
        async def closed():
            await ws.wait_closed()
            record({'event':'closed',**meta(ws),'close_code':getattr(ws,'close_code',None),'close_reason':getattr(ws,'close_reason',None),'received_close':str(getattr(ws,'close_rcvd',None)),'sent_close':str(getattr(ws,'close_sent',None)),'received_first':getattr(ws,'close_rcvd_then_sent',None)})
        asyncio.create_task(closed())
    s._handlers['handshake']=wrapped
for ws in s._sockets.values():record({'event':'already_connected',**meta(ws)})
print(json.dumps({'logging':'active','path':str(OUT/'connections.jsonl'),'active_clients':len(s._sockets),'protocol_changed':False,'persistent_addon_files_changed':False}))
