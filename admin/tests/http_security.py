"""Read-only anonymous checks; --legacy-fixture writes ONLY to the disposable local fixture."""
import argparse, http.cookiejar, json, urllib.error, urllib.request
parser=argparse.ArgumentParser()
parser.add_argument('--port',type=int,default=8756)
parser.add_argument('--legacy-fixture',action='store_true')
args=parser.parse_args()
if args.legacy_fixture and args.port!=8757: raise SystemExit('Legacy writes require the disposable fixture server on port 8757.')
jar=http.cookiejar.CookieJar()
client=urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar))
root=f'http://127.0.0.1:{args.port}'
def call(path,body=None,csrf=None):
 headers={'Content-Type':'application/json'}
 if csrf: headers['X-CSRF-Token']=csrf
 request=urllib.request.Request(root+path,None if body is None else json.dumps(body).encode(),headers)
 try:
  response=client.open(request)
  return response.status,json.load(response)
 except urllib.error.HTTPError as error:
  return error.code,json.load(error) if error.headers.get_content_type()=='application/json' else {}
status,session=call('/api.php')
assert status==200 and session['user'] is None
# Legacy API opens MySQL first; the fixture schema is initialized before these checks.
assert call('/api.php?action=catalog')[0]==401
assert call('/api.php?action=save',{})[0]==403
assert call('/api.php?action=save',{},session['csrf'])[0]==401
assert call('/api.php?action=setup',{},session['csrf'])[0]==403
assert call('/setup-db.php')[0]==404
for path in ['/config.local.php','/src/bootstrap.php','/storage/uploads/anything']:
 assert call(path)[0]==404
cookie=next(c for c in jar if c.name=='rareroll_admin')
assert cookie.has_nonstandard_attr('HttpOnly') and cookie.get_nonstandard_attr('SameSite')=='Strict'
if args.legacy_fixture:
 assert session['backend']=='mysql'
 before=cookie.value
 status,auth=call('/api.php?action=login',{'username':'fixtureadmin','password':'fixture-password-only'},session['csrf'])
 assert status==200
 after=next(c for c in jar if c.name=='rareroll_admin').value
 assert before!=after and auth['csrf']!=session['csrf']
 csrf=auth['csrf']
 status,state=call('/api.php?action=catalog');assert status==200
 catalog=state['catalog'];revision=state['revision']
 assert call('/api.php?action=save',{'revision':revision,'catalog':{'schemaVersion':99}},csrf)[0]==422
 assert call('/api.php?action=save',{'revision':revision-1,'catalog':catalog},csrf)[0]==409
 assert call('/api.php?action=save',{'revision':revision,'catalog':catalog},csrf)[0]==200
 assert call('/api.php?action=publish',{'revision':revision+1},csrf)[0]==200
 status,published=call('/catalog.php');assert status==200 and published['catalog']==catalog
 assert call('/api.php?action=logout',{},csrf)[0]==200
 assert call('/api.php?action=catalog')[0]==401
print('PHP HTTP security checks passed'+(' including actual legacy login/save/publish/logout.' if args.legacy_fixture else '.'))
