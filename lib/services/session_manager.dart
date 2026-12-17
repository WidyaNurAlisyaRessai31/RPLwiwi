
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../data/app_database.dart';
class SessionManager {
 SessionManager._(); static final SessionManager instance=SessionManager._();
 static const _storage=FlutterSecureStorage(); static const _key='manik_user_id';
 Future<void> save(int userId)=>_storage.write(key:_key,value:userId.toString());
 Future<Map<String,Object?>?> restore()async{final v=await _storage.read(key:_key);if(v==null)return null;final id=int.tryParse(v);if(id==null)return null;final u=await AppDatabase.instance.userById(id);if(u==null||(u['email_terverifikasi'] as int? ?? 1)!=1){await clear();return null;}return u;}
 Future<void> clear()=>_storage.delete(key:_key);
}
