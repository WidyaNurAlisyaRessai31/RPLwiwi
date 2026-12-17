
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:math';
import '../models/product.dart';

class AppDatabase {
 AppDatabase._(); static final instance=AppDatabase._(); Future<Database>? _opening;
 Future<Database> get db => _opening ??= _open().catchError((Object e){_opening=null;throw e;});
 Future<Database> _open() async {
  final file=p.join(await getDatabasesPath(),'manik_aksesoris.db');
  return openDatabase(file,version:2,onConfigure:(d)=>d.execute('PRAGMA foreign_keys=ON'),onUpgrade:(d,oldV,newV) async {
   if(oldV<2){
    await d.execute('ALTER TABLE pengguna ADD COLUMN email_terverifikasi INTEGER NOT NULL DEFAULT 1');
    await d.execute('ALTER TABLE pengguna ADD COLUMN firebase_uid TEXT');
   }
  },onCreate:(d,v) async {
   await d.execute('''CREATE TABLE pengguna(id_pengguna INTEGER PRIMARY KEY AUTOINCREMENT,nama TEXT NOT NULL,username TEXT NOT NULL COLLATE NOCASE UNIQUE,email TEXT NOT NULL COLLATE NOCASE UNIQUE,salt TEXT NOT NULL,hash_password TEXT NOT NULL,peran TEXT NOT NULL DEFAULT 'pembeli',email_terverifikasi INTEGER NOT NULL DEFAULT 0,firebase_uid TEXT,dibuat_pada TEXT NOT NULL,diperbarui_pada TEXT NOT NULL)''');
   await d.execute('''CREATE TABLE kategori(id_kategori INTEGER PRIMARY KEY AUTOINCREMENT,nama_kategori TEXT NOT NULL UNIQUE,deskripsi TEXT,aktif INTEGER NOT NULL DEFAULT 1)''');
   await d.execute('''CREATE TABLE produk(id_produk INTEGER PRIMARY KEY AUTOINCREMENT,id_kategori INTEGER NOT NULL,nama TEXT NOT NULL,deskripsi TEXT NOT NULL,harga INTEGER NOT NULL CHECK(harga>=0),gambar TEXT NOT NULL,aktif INTEGER NOT NULL DEFAULT 1,stok INTEGER,FOREIGN KEY(id_kategori) REFERENCES kategori(id_kategori))''');
   await d.execute('''CREATE TABLE keranjang(id_keranjang INTEGER PRIMARY KEY AUTOINCREMENT,id_pengguna INTEGER NOT NULL UNIQUE,diperbarui_pada TEXT NOT NULL,FOREIGN KEY(id_pengguna) REFERENCES pengguna(id_pengguna) ON DELETE CASCADE)''');
   await d.execute('''CREATE TABLE item_keranjang(id_item INTEGER PRIMARY KEY AUTOINCREMENT,id_keranjang INTEGER NOT NULL,id_produk INTEGER NOT NULL,kuantitas INTEGER NOT NULL CHECK(kuantitas>0),harga_saat_ditambahkan INTEGER NOT NULL CHECK(harga_saat_ditambahkan>=0),UNIQUE(id_keranjang,id_produk),FOREIGN KEY(id_keranjang) REFERENCES keranjang(id_keranjang) ON DELETE CASCADE,FOREIGN KEY(id_produk) REFERENCES produk(id_produk))''');
   await d.execute('''CREATE TABLE favorit(id_favorit INTEGER PRIMARY KEY AUTOINCREMENT,id_pengguna INTEGER NOT NULL,id_produk INTEGER NOT NULL,dibuat_pada TEXT NOT NULL,UNIQUE(id_pengguna,id_produk),FOREIGN KEY(id_pengguna) REFERENCES pengguna(id_pengguna) ON DELETE CASCADE,FOREIGN KEY(id_produk) REFERENCES produk(id_produk))''');
   await d.execute('''CREATE TABLE alamat_pengiriman(id_alamat INTEGER PRIMARY KEY AUTOINCREMENT,id_pengguna INTEGER NOT NULL,nama_penerima TEXT NOT NULL,nomor_telepon TEXT NOT NULL,alamat_lengkap TEXT NOT NULL,catatan TEXT,FOREIGN KEY(id_pengguna) REFERENCES pengguna(id_pengguna) ON DELETE CASCADE)''');
   await d.execute('''CREATE TABLE pesanan(id_pesanan INTEGER PRIMARY KEY AUTOINCREMENT,nomor_pesanan TEXT NOT NULL UNIQUE,id_pengguna INTEGER NOT NULL,tanggal_pesanan TEXT NOT NULL,nama_penerima TEXT NOT NULL,nomor_telepon TEXT NOT NULL,alamat_snapshot TEXT NOT NULL,kurir TEXT NOT NULL,ongkir INTEGER NOT NULL CHECK(ongkir>=0),biaya_tambahan INTEGER NOT NULL DEFAULT 0 CHECK(biaya_tambahan>=0),total INTEGER NOT NULL CHECK(total>=0),metode_pembayaran TEXT NOT NULL,status TEXT NOT NULL DEFAULT 'Menunggu konfirmasi',FOREIGN KEY(id_pengguna) REFERENCES pengguna(id_pengguna))''');
   await d.execute('''CREATE TABLE detail_pesanan(id_detail INTEGER PRIMARY KEY AUTOINCREMENT,id_pesanan INTEGER NOT NULL,id_produk INTEGER,nama_produk_snapshot TEXT NOT NULL,harga_snapshot INTEGER NOT NULL,kuantitas INTEGER NOT NULL CHECK(kuantitas>0),subtotal INTEGER NOT NULL,FOREIGN KEY(id_pesanan) REFERENCES pesanan(id_pesanan) ON DELETE CASCADE,FOREIGN KEY(id_produk) REFERENCES produk(id_produk) ON DELETE SET NULL)''');
   final cats=['Gelang','Kalung','Anting','Jepit Rambut','Cincin','Bros','Charm Tas','Set Aksesoris'];
   for(final c in cats){await d.insert('kategori',{'nama_kategori':c,'deskripsi':'Kategori $c','aktif':1});}
   final data=[
    ['Gelang Mutiara','Gelang','Gelang manik bernuansa pink yang cocok untuk dipakai sehari-hari.','assets/images/gelang_mutiara.jpg',25000],
    ['Kalung Pink','Kalung','Kalung manik dengan warna lembut dan gaya feminin.','assets/images/kalung_pink.jpg',20000],
    ['Anting Bunga','Anting','Anting bunga ringan untuk melengkapi penampilan.','assets/images/anting_bunga.jpg',22000],
    ['Jepit Rambut','Jepit Rambut','Jepit rambut manik dengan desain manis dan ceria.','assets/images/jepit_rambut.jpg',18000],
    ['Cincin Manik','Cincin','Cincin manik sederhana yang mudah dipadukan dengan outfit.','assets/images/cincin_manik.jpg',20000],
    ['Bros Cantik','Bros','Bros dekoratif untuk tas, hijab, atau pakaian.','assets/images/bros_manik.jpg',27000],
    ['Charm Bag','Charm Tas','Charm tas lucu sebagai pemanis tas favoritmu.','assets/images/charm.jpg',30000],
    ['Set Aksesoris','Set Aksesoris','Paket aksesoris pilihan untuk hadiah atau koleksi pribadi.','assets/images/set_aksesoris.jpg',55000]];
   for(final x in data){final c=await d.query('kategori',where:'nama_kategori=?',whereArgs:[x[1]]);await d.insert('produk',{'id_kategori':c.first['id_kategori'],'nama':x[0],'deskripsi':x[2],'gambar':x[3],'harga':x[4],'aktif':1,'stok':100});}
   final salt=_salt(),now=DateTime.now().toIso8601String();
   await d.insert('pengguna',{'nama':'Administrator','username':'admin','email':'admin@manik.local','salt':salt,'hash_password':_hash(salt,'admin123'),'peran':'admin','email_terverifikasi':1,'dibuat_pada':now,'diperbarui_pada':now});
  });
 }
 static String _salt(){final r=Random.secure();return List.generate(16,(_)=>r.nextInt(256).toRadixString(16).padLeft(2,'0')).join();}
 static String _hash(String s,String p)=>sha256.convert(utf8.encode('$s:$p')).toString();
 Future<Map<String,Object?>?> userById(int id) async {final d=await db;final r=await d.query('pengguna',where:'id_pengguna=?',whereArgs:[id],limit:1);return r.isEmpty?null:r.first;}
 Future<Map<String,Object?>?> findUser(String identity) async {final d=await db;final r=await d.query('pengguna',where:'username=? COLLATE NOCASE OR email=? COLLATE NOCASE',whereArgs:[identity.trim(),identity.trim()],limit:1);return r.isEmpty?null:r.first;}
 Future<Map<String,Object?>?> findUserByEmail(String email) async {final d=await db;final r=await d.query('pengguna',where:'email=? COLLATE NOCASE',whereArgs:[email.trim()],limit:1);return r.isEmpty?null:r.first;}
 bool verifyPassword(Map<String,Object?> user,String password)=>user['hash_password']==_hash(user['salt'] as String,password);
 Future<Map<String,Object?>?> login(String identity,String password) async {final u=await findUser(identity);if(u==null||!verifyPassword(u,password))return null;return u;}
 Future<String?> checkRegistrationAvailability(String username,String email) async {
  final d=await db;
  final emailDup=await d.query('pengguna',columns:['id_pengguna'],where:'email=? COLLATE NOCASE',whereArgs:[email.trim()],limit:1);
  if(emailDup.isNotEmpty)return 'Email sudah terdaftar. Tidak dapat mendaftar lagi dengan email yang sama.';
  final userDup=await d.query('pengguna',columns:['id_pengguna'],where:'username=? COLLATE NOCASE',whereArgs:[username.trim()],limit:1);
  if(userDup.isNotEmpty)return 'Username sudah digunakan.';
  return null;
 }
 Future<String?> register(String name,String username,String email,String password,{String? firebaseUid,bool emailVerified=false}) async {
  final err=await checkRegistrationAvailability(username,email);
  if(err!=null)return err;
  final d=await db;final s=_salt(),n=DateTime.now().toIso8601String();
  await d.insert('pengguna',{'nama':name.trim(),'username':username.trim(),'email':email.trim().toLowerCase(),'salt':s,'hash_password':_hash(s,password),'peran':'pembeli','email_terverifikasi':emailVerified?1:0,'firebase_uid':firebaseUid,'dibuat_pada':n,'diperbarui_pada':n});
  return null;
 }
 Future<void> markEmailVerified(int id,{String? firebaseUid}) async {
  final d=await db;
  final values=<String,Object?>{'email_terverifikasi':1,'diperbarui_pada':DateTime.now().toIso8601String()};
  if(firebaseUid!=null)values['firebase_uid']=firebaseUid;
  await d.update('pengguna',values,where:'id_pengguna=?',whereArgs:[id]);
 }
 Future<void> syncPassword(int id,String password) async {
  final d=await db;final salt=_salt();
  await d.update('pengguna',{'salt':salt,'hash_password':_hash(salt,password),'diperbarui_pada':DateTime.now().toIso8601String()},where:'id_pengguna=?',whereArgs:[id]);
 }
 Future<Map<String,Object?>> upsertVerifiedFirebaseUser({required String name,required String email,required String password,required String firebaseUid}) async {
  final cleanEmail=email.trim().toLowerCase();
  final existing=await findUserByEmail(cleanEmail);
  if(existing!=null){
   final id=existing['id_pengguna'] as int;
   await markEmailVerified(id,firebaseUid:firebaseUid);
   await syncPassword(id,password);
   return (await userById(id))!;
  }
  final d=await db;
  final base=(cleanEmail.split('@').first.replaceAll(RegExp(r'[^a-zA-Z0-9_]'),'')).trim();
  var candidate=base.length>=3?base:'user${firebaseUid.substring(0,4)}';
  while((await d.query('pengguna',columns:['id_pengguna'],where:'username=? COLLATE NOCASE',whereArgs:[candidate],limit:1)).isNotEmpty){
   candidate='${base.isEmpty?'user':base}_${Random().nextInt(9000)+1000}';
  }
  final s=_salt(),n=DateTime.now().toIso8601String();
  final id=await d.insert('pengguna',{'nama':name.trim().isEmpty?candidate:name.trim(),'username':candidate,'email':cleanEmail,'salt':s,'hash_password':_hash(s,password),'peran':'pembeli','email_terverifikasi':1,'firebase_uid':firebaseUid,'dibuat_pada':n,'diperbarui_pada':n});
  return (await userById(id))!;
 }
 Future<List<Product>> products({String? category,String? search}) async {final d=await db;final w=['p.aktif=1','k.aktif=1'];final a=<Object?>[];if(category!=null&&category!='Semua'){w.add('k.nama_kategori=?');a.add(category);}if(search!=null&&search.trim().isNotEmpty){w.add('(p.nama LIKE ? OR p.deskripsi LIKE ? OR k.nama_kategori LIKE ?)');a.addAll(['%${search.trim()}%','%${search.trim()}%','%${search.trim()}%']);}final r=await d.rawQuery('SELECT p.id_produk AS id,p.nama AS name,k.nama_kategori AS category,p.gambar AS image,p.deskripsi AS description,p.harga AS price,p.stok AS stock FROM produk p JOIN kategori k ON k.id_kategori=p.id_kategori WHERE ${w.join(' AND ')} ORDER BY p.id_produk',a);return r.map(Product.fromMap).toList();}
 Future<List<String>> categories() async {final d=await db;final r=await d.query('kategori',columns:['nama_kategori'],where:'aktif=1',orderBy:'id_kategori');return r.map((e)=>e['nama_kategori'] as String).toList();}
 Future<int> _cartId(int uid,DatabaseExecutor d) async {final r=await d.query('keranjang',where:'id_pengguna=?',whereArgs:[uid]);if(r.isNotEmpty)return r.first['id_keranjang'] as int;return d.insert('keranjang',{'id_pengguna':uid,'diperbarui_pada':DateTime.now().toIso8601String()});}
 Future<String?> addCart(int uid,Product p) async {final d=await db;final id=await _cartId(uid,d);
  final stock=(await d.query('produk',columns:['stok'],where:'id_produk=?',whereArgs:[p.id])).first['stok'] as int?;
  final cur=await d.query('item_keranjang',columns:['kuantitas'],where:'id_keranjang=? AND id_produk=?',whereArgs:[id,p.id]);
  final qty=cur.isEmpty?0:cur.first['kuantitas'] as int;
  if(stock!=null&&qty+1>stock)return 'Stok ${p.name} hanya tersisa $stock.';
  await d.rawInsert('INSERT INTO item_keranjang(id_keranjang,id_produk,kuantitas,harga_saat_ditambahkan) VALUES(?,?,1,?) ON CONFLICT(id_keranjang,id_produk) DO UPDATE SET kuantitas=kuantitas+1',[id,p.id,p.price]);return null;}
 Future<List<Map<String,Object?>>> cart(int uid) async {final d=await db;final id=await _cartId(uid,d);return d.rawQuery('SELECT i.id_item,i.kuantitas,i.harga_saat_ditambahkan,p.id_produk AS id,p.nama AS name,p.gambar AS image,p.deskripsi AS description,k.nama_kategori AS category FROM item_keranjang i JOIN produk p ON p.id_produk=i.id_produk JOIN kategori k ON k.id_kategori=p.id_kategori WHERE i.id_keranjang=?',[id]);}
 Future<String?> setQuantity(int id,int q) async {final d=await db;if(q<1){await d.delete('item_keranjang',where:'id_item=?',whereArgs:[id]);return null;}
  final r=await d.rawQuery('SELECT p.stok,p.nama FROM item_keranjang i JOIN produk p ON p.id_produk=i.id_produk WHERE i.id_item=?',[id]);
  if(r.isNotEmpty){final stock=r.first['stok'] as int?;if(stock!=null&&q>stock)return 'Stok ${r.first['nama']} hanya tersisa $stock.';}
  await d.update('item_keranjang',{'kuantitas':q},where:'id_item=?',whereArgs:[id]);return null;}
 Future<void> toggleFavorite(int uid,int pid) async {final d=await db;final r=await d.query('favorit',where:'id_pengguna=? AND id_produk=?',whereArgs:[uid,pid]);if(r.isEmpty){await d.insert('favorit',{'id_pengguna':uid,'id_produk':pid,'dibuat_pada':DateTime.now().toIso8601String()});}else{await d.delete('favorit',where:'id_favorit=?',whereArgs:[r.first['id_favorit']]);}}
 Future<List<Product>> favorites(int uid) async {final d=await db;final r=await d.rawQuery('SELECT p.id_produk AS id,p.nama AS name,k.nama_kategori AS category,p.gambar AS image,p.deskripsi AS description,p.harga AS price,p.stok AS stock FROM favorit f JOIN produk p ON p.id_produk=f.id_produk JOIN kategori k ON k.id_kategori=p.id_kategori WHERE f.id_pengguna=?',[uid]);return r.map(Product.fromMap).toList();}
 Future<int> createOrder(int uid,{required String recipient,required String phone,required String address,required String courier,required String payment,required int shipping}) async {final d=await db;return d.transaction((t)async{final c=await t.query('keranjang',where:'id_pengguna=?',whereArgs:[uid]);if(c.isEmpty)throw Exception('Keranjang kosong.');final items=await t.rawQuery('SELECT i.id_produk,i.kuantitas,p.nama,p.harga,p.stok FROM item_keranjang i JOIN produk p ON p.id_produk=i.id_produk WHERE i.id_keranjang=?',[c.first['id_keranjang']]);if(items.isEmpty)throw Exception('Keranjang kosong.');var sub=0;for(final x in items){final q=x['kuantitas'] as int;final stock=x['stok'] as int?;if(stock!=null&&q>stock)throw Exception('Stok ${x['nama']} tidak mencukupi.');sub+=(x['harga'] as int)*q;}final now=DateTime.now();final id=await t.insert('pesanan',{'nomor_pesanan':'MA${now.microsecondsSinceEpoch}','id_pengguna':uid,'tanggal_pesanan':now.toIso8601String(),'nama_penerima':recipient,'nomor_telepon':phone,'alamat_snapshot':address,'kurir':courier,'ongkir':shipping,'biaya_tambahan':0,'total':sub+shipping,'metode_pembayaran':payment,'status':payment=='COD'?'Diproses':'Menunggu konfirmasi'});for(final x in items){final q=x['kuantitas'] as int,price=x['harga'] as int;await t.insert('detail_pesanan',{'id_pesanan':id,'id_produk':x['id_produk'],'nama_produk_snapshot':x['nama'],'harga_snapshot':price,'kuantitas':q,'subtotal':price*q});if(x['stok']!=null){await t.rawUpdate('UPDATE produk SET stok=stok-? WHERE id_produk=?',[q,x['id_produk']]);}}await t.delete('item_keranjang',where:'id_keranjang=?',whereArgs:[c.first['id_keranjang']]);return id;});}


 Future<String?> updateProfile(int id,String name,String email) async {final d=await db;final r=await d.query('pengguna',where:'email=? COLLATE NOCASE AND id_pengguna<>?',whereArgs:[email.trim(),id]);if(r.isNotEmpty)return 'Email sudah digunakan akun lain.';await d.update('pengguna',{'nama':name.trim(),'email':email.trim().toLowerCase(),'diperbarui_pada':DateTime.now().toIso8601String()},where:'id_pengguna=?',whereArgs:[id]);return null;}
 Future<String?> changePassword(int id,String oldPassword,String newPassword) async {final d=await db;final r=await d.query('pengguna',where:'id_pengguna=?',whereArgs:[id],limit:1);if(r.isEmpty||!verifyPassword(r.first,oldPassword))return 'Password lama tidak sesuai.';final salt=_salt();await d.update('pengguna',{'salt':salt,'hash_password':_hash(salt,newPassword),'diperbarui_pada':DateTime.now().toIso8601String()},where:'id_pengguna=?',whereArgs:[id]);return null;}
 Future<void> addCategory(String name,String description) async {final d=await db;await d.insert('kategori',{'nama_kategori':name.trim(),'deskripsi':description.trim(),'aktif':1});}
 Future<void> updateCategory(String oldName,String name,String description) async {final d=await db;await d.update('kategori',{'nama_kategori':name.trim(),'deskripsi':description.trim()},where:'nama_kategori=?',whereArgs:[oldName]);}
 Future<void> deactivateCategory(String name) async {final d=await db;await d.update('kategori',{'aktif':0},where:'nama_kategori=?',whereArgs:[name]);}
 Future<void> saveProduct({int? id,required String name,required String category,required String description,required int price,required String image,int? stock}) async {
  final d=await db;final c=await d.query('kategori',where:'nama_kategori=?',whereArgs:[category]);
  if(c.isEmpty)throw Exception('Kategori tidak ditemukan.');
  final values={'id_kategori':c.first['id_kategori'],'nama':name,'deskripsi':description,'harga':price,'gambar':image,'aktif':1,'stok':stock};
  if(id==null){await d.insert('produk',values);}else{await d.update('produk',values,where:'id_produk=?',whereArgs:[id]);}
 }
 Future<void> deactivateProduct(int id) async {final d=await db;await d.update('produk',{'aktif':0},where:'id_produk=?',whereArgs:[id]);}
 Future<List<Map<String,Object?>>> orders(int uid) async {final d=await db;return d.query('pesanan',where:'id_pengguna=?',whereArgs:[uid],orderBy:'tanggal_pesanan DESC');}
 Future<List<Map<String,Object?>>> allOrders() async {final d=await db;return d.query('pesanan',orderBy:'tanggal_pesanan DESC');}
 Future<String?> updateOrderStatus(int id,String status) async {final d=await db;return d.transaction((t)async{
  final r=await t.query('pesanan',columns:['status'],where:'id_pesanan=?',whereArgs:[id],limit:1);if(r.isEmpty)return 'Pesanan tidak ditemukan.';
  final old=r.first['status'] as String;if(old==status)return null;
  if(old=='Dibatalkan')return 'Pesanan yang sudah dibatalkan tidak dapat diubah.';
  if(status=='Dibatalkan'){final items=await t.query('detail_pesanan',where:'id_pesanan=? AND id_produk IS NOT NULL',whereArgs:[id]);for(final x in items){await t.rawUpdate('UPDATE produk SET stok=stok+? WHERE id_produk=? AND stok IS NOT NULL',[x['kuantitas'],x['id_produk']]);}}
  await t.update('pesanan',{'status':status},where:'id_pesanan=?',whereArgs:[id]);return null;});}
}
