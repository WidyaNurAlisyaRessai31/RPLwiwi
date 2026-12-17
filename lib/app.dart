import 'package:flutter/material.dart';
import 'constants.dart';
import 'models/product.dart';
import 'data/app_database.dart';
import 'services/firebase_auth_service.dart';
import 'services/session_manager.dart';
import 'pages/auth_page.dart';

class ManikAksesorisApp extends StatelessWidget {
 const ManikAksesorisApp({super.key});
 @override Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false,title:'Manik Aksesoris',
 theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:pink),scaffoldBackgroundColor:softPink,useMaterial3:true),
 home:const AuthPage());
}
class MainPage extends StatefulWidget {
 final Map<String,Object?> user;
 const MainPage({super.key,required this.user});
 @override State<MainPage> createState()=>_MainPageState();
}
class _MainPageState extends State<MainPage>{
 int tab=0; late Map<String,Object?> currentUser; final db=AppDatabase.instance; List<Product> items=[];List<String> cats=[];List<Map<String,Object?>> cart=[];List<Map<String,Object?>> orders=[];List<Product> fav=[];bool loading=true;String category='Semua';String? loadError;String searchQuery='';
 int get uid=>currentUser['id_pengguna'] as int;bool get admin=>currentUser['peran']=='admin';
 @override void initState(){super.initState();currentUser=Map<String,Object?>.from(widget.user);_load();}
 Future<void> _load()async{try{final p=await db.products();final c=await db.categories();final k=await db.cart(uid);final o=admin?await db.allOrders():await db.orders(uid);final f=await db.favorites(uid);if(!mounted)return;setState((){items=p;cats=c;cart=k;orders=o;fav=f;loading=false;loadError=null;});}catch(e){if(!mounted)return;setState((){loading=false;loadError='$e';});}}
 void _snack(String m){if(!mounted)return;ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(m)));}
 String _clean(Object e)=>e.toString().replaceFirst('Exception: ','');
 String _fmtDate(Object? v){final s=v.toString();return s.length>=16?s.substring(0,16).replaceFirst('T',' '):s;}
 List<Product> _visible(List<Product> l){final q=searchQuery.trim().toLowerCase();if(q.isEmpty)return l;return l.where((p)=>p.name.toLowerCase().contains(q)||p.category.toLowerCase().contains(q)||p.description.toLowerCase().contains(q)).toList();}
 Widget _searchBanner()=>searchQuery.trim().isEmpty?const SizedBox.shrink():Padding(padding:const EdgeInsets.only(bottom:12),child:InputChip(avatar:const Icon(Icons.search,size:18),label:Text('Hasil pencarian: $searchQuery'),onDeleted:()=>setState(()=>searchQuery='')));
 Future<void> _add(Product p)async{try{final err=await db.addCart(uid,p);await _load();_snack(err??'${p.name} masuk ke keranjang');}catch(e){_snack(_clean(e));}}
 Future<void> _logout()async{await FirebaseAuthService.instance.signOut();await SessionManager.instance.clear();if(!mounted)return;Navigator.pushAndRemoveUntil(context,MaterialPageRoute(builder:(_)=>const AuthPage()),(_)=>false);}
 int get total=>cart.fold(0,(s,x)=>s+(x['harga_saat_ditambahkan'] as int)*(x['kuantitas'] as int));
 @override Widget build(BuildContext context){if(loading)return const Scaffold(body:Center(child:CircularProgressIndicator()));
 if(loadError!=null)return Scaffold(body:Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.error_outline,color:pink,size:48),const SizedBox(height:12),Text('Data gagal dimuat:\n$loadError',textAlign:TextAlign.center),const SizedBox(height:16),ElevatedButton(onPressed:(){setState(()=>loading=true);_load();},child:const Text('Coba lagi')),TextButton(onPressed:_logout,child:const Text('Logout'))]))));
 final pages=[_home(),_categories(),_cart(),_profile()];
 return Scaffold(appBar:AppBar(title:const Text('Manik Aksesoris',style:TextStyle(fontWeight:FontWeight.bold)),centerTitle:true,backgroundColor:lightPink,foregroundColor:darkPink,
 actions:[IconButton(onPressed:_search,icon:const Icon(Icons.search))]),
 body:pages[tab],bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),
 destinations:[const NavigationDestination(icon:Icon(Icons.home_outlined),label:'Beranda'),const NavigationDestination(icon:Icon(Icons.category_outlined),label:'Kategori'),NavigationDestination(icon:Badge(isLabelVisible:cart.isNotEmpty,label:Text('${cart.fold<int>(0,(s,x)=>s+(x['kuantitas'] as int))}'),child:const Icon(Icons.shopping_bag_outlined)),label:'Keranjang'),const NavigationDestination(icon:Icon(Icons.person_outline),label:'Profil')]));
 }
 Widget _home()=>RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[
 Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:pink,borderRadius:BorderRadius.circular(22)),child:Text('Hai, ${currentUser['nama']}! 💕\nTemukan aksesoris cantik untuk melengkapi gayamu.',style:const TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w600))),
 const SizedBox(height:20),const Text('Kategori Populer',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:darkPink)),
 SizedBox(height:56,child:ListView(scrollDirection:Axis.horizontal,children:cats.map((c)=>Padding(padding:const EdgeInsets.only(right:9),child:ActionChip(avatar:const Icon(Icons.auto_awesome,color:pink),label:Text(c),onPressed:(){setState(()=>category=c);_openCategory(c);}))).toList())),
 const Text('Produk Pilihan',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:darkPink)),const SizedBox(height:12),
 _searchBanner(),_grid(_visible(items))]));
 Widget _grid(List<Product> list)=>list.isEmpty?const Padding(padding:EdgeInsets.all(32),child:Center(child:Text('Produk tidak ditemukan.'))):GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),itemCount:list.length,gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:230,mainAxisSpacing:12,crossAxisSpacing:12,childAspectRatio:.66),itemBuilder:(c,i)=>_productCard(list[i]));
 Widget _productCard(Product p)=>Card(clipBehavior:Clip.antiAlias,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Expanded(child:InkWell(onTap:()=>_detail(p),child:Image.asset(p.image,fit:BoxFit.cover,width:double.infinity,errorBuilder:(_,_,_)=>const Center(child:Icon(Icons.image_not_supported))))),
 Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Text(p.name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold)),Text(rupiah(p.price),style:const TextStyle(color:pink,fontWeight:FontWeight.bold)),
 Row(children:[IconButton(visualDensity:VisualDensity.compact,onPressed:()async{await db.toggleFavorite(uid,p.id);await _load();},icon:Icon(fav.any((x)=>x.id==p.id)?Icons.favorite:Icons.favorite_border,color:pink)),
 Expanded(child:ElevatedButton(onPressed:(p.stock!=null&&p.stock!<=0)?null:()=>_add(p),style:ElevatedButton.styleFrom(backgroundColor:pink,foregroundColor:Colors.white),child:Text((p.stock!=null&&p.stock!<=0)?'Habis':'Tambah')))])
 ]))]));
 Widget _categories()=>ListView(padding:const EdgeInsets.all(16),children:[
 Wrap(spacing:8,runSpacing:8,children:['Semua',...cats].map((c)=>ChoiceChip(label:Text(c),selected:category==c,onSelected:(_){setState(()=>category=c);})).toList()),
 const SizedBox(height:12),_searchBanner(),_grid(_visible(category=='Semua'?items:items.where((p)=>p.category==category).toList()))]);
 void _openCategory(String c){setState(()=>tab=1);}
 Widget _cart()=>cart.isEmpty?const Center(child:Text('Keranjang masih kosong. Yuk pilih aksesoris favoritmu!')):ListView(padding:const EdgeInsets.all(16),children:[
 const Text('Keranjang Belanja',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold,color:darkPink)),
 ...cart.map((x){final q=x['kuantitas'] as int;final price=x['harga_saat_ditambahkan'] as int;return Card(child:Padding(padding:const EdgeInsets.all(10),child:Row(children:[
  ClipRRect(borderRadius:BorderRadius.circular(10),child:Image.asset(x['image'] as String,width:64,height:64,fit:BoxFit.cover,errorBuilder:(_,_,_)=>const SizedBox(width:64,height:64,child:Icon(Icons.image)))),
  const SizedBox(width:12),
  Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(x['name'] as String,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold)),Text('${rupiah(price)} • Subtotal ${rupiah(price*q)}',style:const TextStyle(fontSize:12)),
   Row(children:[
    IconButton(visualDensity:VisualDensity.compact,onPressed:()=>_setQty(x['id_item'] as int,q-1),icon:const Icon(Icons.remove_circle_outline)),
    Text('$q'),
    IconButton(visualDensity:VisualDensity.compact,onPressed:()=>_setQty(x['id_item'] as int,q+1),icon:const Icon(Icons.add_circle_outline)),
    const Spacer(),
    IconButton(visualDensity:VisualDensity.compact,onPressed:()=>_setQty(x['id_item'] as int,0),icon:const Icon(Icons.delete_outline,color:Colors.red))])]))])));}),
  Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[_line('Subtotal',rupiah(total)),const SizedBox(height:12),SizedBox(width:double.infinity,child:ElevatedButton(onPressed:_checkout,style:ElevatedButton.styleFrom(backgroundColor:pink,foregroundColor:Colors.white),child:const Text('Lanjut Checkout')))])))
 ]);
 Future<void> _setQty(int itemId,int q)async{try{final err=await db.setQuantity(itemId,q);await _load();if(err!=null)_snack(err);}catch(e){_snack(_clean(e));}}
 Widget _line(String a,String b)=>Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text(a),Text(b,style:const TextStyle(fontWeight:FontWeight.bold))]);
 Future<void> _checkout()async{
 final form=GlobalKey<FormState>();final name=TextEditingController(text:currentUser['nama'] as String);final phone=TextEditingController();final address=TextEditingController();String courier='JNE',payment='Transfer Bank';
 final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('Checkout'),content:SizedBox(width:420,child:SingleChildScrollView(child:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
 TextFormField(controller:name,decoration:const InputDecoration(labelText:'Nama penerima'),validator:(v)=>v==null||v.trim().isEmpty?'Nama penerima wajib diisi':null),
 TextFormField(controller:phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'Nomor telepon'),validator:(v)=>v==null||v.trim().length<8?'Nomor telepon tidak valid':null),
 TextFormField(controller:address,maxLines:3,decoration:const InputDecoration(labelText:'Alamat lengkap'),validator:(v)=>v==null||v.trim().length<8?'Alamat lengkap wajib diisi':null),
 DropdownButtonFormField<String>(initialValue:courier,decoration:const InputDecoration(labelText:'Kurir'),items:['JNE','J&T','SiCepat'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setD(()=>courier=v!)),
 DropdownButtonFormField<String>(initialValue:payment,decoration:const InputDecoration(labelText:'Pembayaran'),items:['Transfer Bank','COD'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setD(()=>payment=v!)),
 const SizedBox(height:8),const Text('Ongkir estimasi: Rp10.000 (nilai demonstrasi, dapat dikonfigurasi)'),
 Text('Total: ${rupiah(total+10000)}',style:const TextStyle(fontWeight:FontWeight.bold))
 ])))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),ElevatedButton(onPressed:(){if(form.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Buat Pesanan'))])));
 if(ok!=true){name.dispose();phone.dispose();address.dispose();return;}
 try{await db.createOrder(uid,recipient:name.text.trim(),phone:phone.text.trim(),address:address.text.trim(),courier:courier,payment:payment,shipping:10000);await _load();_snack('Pesanan berhasil disimpan.');}catch(e){_snack(_clean(e));}
 name.dispose();phone.dispose();address.dispose();
 }
 Widget _profile()=>ListView(padding:const EdgeInsets.all(16),children:[
 Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.person)),title:Text(currentUser['nama'] as String),subtitle:Text('${currentUser['username']} • ${currentUser['email']}'),)),
 ListTile(leading:const Icon(Icons.edit,color:pink),title:const Text('Ubah Profil'),onTap:_editProfile),
 ListTile(leading:const Icon(Icons.lock_reset,color:pink),title:const Text('Ubah Password'),onTap:_changePassword),
 ListTile(leading:const Icon(Icons.favorite,color:pink),title:const Text('Favorit'),subtitle:Text('${fav.length} produk tersimpan'),onTap:()=>_showFavorites()),
 ListTile(leading:const Icon(Icons.receipt_long,color:pink),title:const Text('Riwayat Pesanan'),subtitle:Text('${orders.length} pesanan'),onTap:()=>_showOrders()),
 if(admin)...[
 ListTile(leading:const Icon(Icons.inventory_2,color:pink),title:const Text('Kelola Produk (Admin)'),onTap:()=>_adminProducts()),
 ListTile(leading:const Icon(Icons.category,color:pink),title:const Text('Kelola Kategori (Admin)'),onTap:()=>_adminCategory()),
 ListTile(leading:const Icon(Icons.admin_panel_settings,color:pink),title:const Text('Kelola Status Pesanan (Admin)'),onTap:()=>_adminOrders()),
],
 ListTile(leading:const Icon(Icons.logout,color:pink),title:const Text('Logout'),onTap:()=>showDialog(context:context,builder:(c)=>AlertDialog(title:const Text('Logout'),content:const Text('Keluar dari akun?'),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Batal')),TextButton(onPressed:(){Navigator.pop(c);_logout();},child:const Text('Ya, Logout'))])))
 ]);

 Future<void> _editProfile()async{
 final name=TextEditingController(text:currentUser['nama'] as String),email=TextEditingController(text:currentUser['email'] as String);final key=GlobalKey<FormState>();
 final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Ubah Profil'),content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
 TextFormField(controller:name,decoration:const InputDecoration(labelText:'Nama lengkap'),validator:(v)=>v==null||v.trim().isEmpty?'Nama wajib diisi':null),
 TextFormField(controller:email,decoration:const InputDecoration(labelText:'Email'),validator:(v)=>v==null||!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())?'Email tidak valid':null)])),
 actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),ElevatedButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Simpan'))]));
 if(ok==true){final error=await db.updateProfile(uid,name.text,email.text);
 if(!mounted)return;
 if(error==null){setState((){currentUser['nama']=name.text.trim();currentUser['email']=email.text.trim().toLowerCase();});}if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(error??'Profil berhasil diperbarui.')));}
 name.dispose();email.dispose();
 }
 Future<void> _changePassword()async{
 final old=TextEditingController(),next=TextEditingController(),confirm=TextEditingController();final key=GlobalKey<FormState>();
 final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Ubah Password'),content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
 TextFormField(controller:old,obscureText:true,decoration:const InputDecoration(labelText:'Password lama'),validator:(v)=>v==null||v.isEmpty?'Password lama wajib diisi':null),
 TextFormField(controller:next,obscureText:true,decoration:const InputDecoration(labelText:'Password baru'),validator:(v)=>v==null||v.length<6?'Password baru minimal 6 karakter':null),
 TextFormField(controller:confirm,obscureText:true,decoration:const InputDecoration(labelText:'Konfirmasi password'),validator:(v)=>v!=next.text?'Konfirmasi password tidak sama':null)])),
 actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),ElevatedButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Simpan'))]));
if(ok==true){final error=await db.changePassword(uid,old.text,next.text);if(!mounted){old.dispose();next.dispose();confirm.dispose();return;}ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(error??'Password berhasil diubah.')));}
 old.dispose();next.dispose();confirm.dispose();
 }
 void _showFavorites(){showModalBottomSheet(context:context,isScrollControlled:true,builder:(_)=>SizedBox(height:500,child:ListView(children:fav.map((p)=>ListTile(title:Text(p.name),subtitle:Text(rupiah(p.price)),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()async{await db.toggleFavorite(uid,p.id);await _load();if(mounted)Navigator.pop(context);}),onTap:()=>_detail(p))).toList())));}
 void _showOrders(){showModalBottomSheet(context:context,isScrollControlled:true,builder:(_)=>SizedBox(height:500,child:ListView(children:orders.map((o)=>ListTile(title:Text(o['nomor_pesanan'] as String),subtitle:Text('${_fmtDate(o['tanggal_pesanan'])} • ${o['status']}'),trailing:Text(rupiah(o['total'] as int)))).toList())));}



Future<void> _adminCategory()async{
 await showModalBottomSheet(context:context,isScrollControlled:true,builder:(ctx)=>SizedBox(height:500,child:Column(children:[
 Padding(padding:const EdgeInsets.all(12),child:Row(children:[const Expanded(child:Text('Kelola Kategori',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),IconButton(onPressed:(){Navigator.pop(ctx);_categoryForm();},icon:const Icon(Icons.add_circle,color:pink))])),
 Expanded(child:ListView(children:cats.map((c)=>ListTile(title:Text(c),trailing:PopupMenuButton<String>(onSelected:(v)async{if(v=='edit'){Navigator.pop(ctx);_categoryForm(oldName:c);}else{await db.deactivateCategory(c);await _load();if(!mounted)return;if(ctx.mounted){Navigator.pop(ctx);_adminCategory();}}},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Ubah')),PopupMenuItem(value:'off',child:Text('Nonaktifkan'))]))).toList()))
 ])));
 }
 Future<void> _categoryForm({String? oldName})async{
 final name=TextEditingController(text:oldName??''),desc=TextEditingController();final key=GlobalKey<FormState>();
 final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(oldName==null?'Tambah Kategori':'Ubah Kategori'),content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
 TextFormField(controller:name,decoration:const InputDecoration(labelText:'Nama kategori'),validator:(v)=>v==null||v.trim().isEmpty?'Nama kategori wajib diisi':null),
 TextFormField(controller:desc,decoration:const InputDecoration(labelText:'Deskripsi'))])),
 actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),ElevatedButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Simpan'))]));
 if(ok==true){try{if(oldName==null){await db.addCategory(name.text,desc.text);}else{await db.updateCategory(oldName,name.text,desc.text);}await _load();if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Kategori berhasil disimpan.')));}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Nama kategori sudah digunakan atau tidak valid.')));}}
 name.dispose();desc.dispose();
 }
void _adminProducts(){showModalBottomSheet(context:context,isScrollControlled:true,builder:(ctx)=>StatefulBuilder(builder:(ctx,setSheet)=>SizedBox(height:MediaQuery.of(ctx).size.height*.75,child:Column(children:[
 Padding(padding:const EdgeInsets.all(12),child:Row(children:[const Expanded(child:Text('Kelola Produk',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),IconButton(onPressed:()=>_productForm(),icon:const Icon(Icons.add_circle,color:pink))])),
 Expanded(child:ListView(children:items.map((p)=>ListTile(title:Text(p.name),subtitle:Text('${p.category} • ${rupiah(p.price)}'),trailing:PopupMenuButton<String>(onSelected:(v)async{if(v=='hapus'){await db.deactivateProduct(p.id);await _load();if(!mounted)return;if(ctx.mounted){Navigator.pop(ctx);_adminProducts();}}else if(v=='edit'){Navigator.pop(ctx);_productForm(product:p);}},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Ubah')),PopupMenuItem(value:'hapus',child:Text('Nonaktifkan'))]))).toList()))
 ]))));}
 Future<void> _productForm({Product? product})async{
 final key=GlobalKey<FormState>();final name=TextEditingController(text:product?.name??'');final description=TextEditingController(text:product?.description??'');final price=TextEditingController(text:product?.price.toString()??'');final image=TextEditingController(text:product?.image??'assets/images/gelang_mutiara.jpg');final stock=TextEditingController(text:product==null?'100':(product.stock?.toString()??''));String cat=product?.category??(cats.isNotEmpty?cats.first:'Gelang');
 final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:Text(product==null?'Tambah Produk':'Ubah Produk'),content:SingleChildScrollView(child:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
 TextFormField(controller:name,decoration:const InputDecoration(labelText:'Nama produk'),validator:(v)=>v==null||v.trim().isEmpty?'Nama wajib diisi':null),
 TextFormField(controller:description,decoration:const InputDecoration(labelText:'Deskripsi'),maxLines:2,validator:(v)=>v==null||v.trim().isEmpty?'Deskripsi wajib diisi':null),
 TextFormField(controller:price,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Harga (angka)'),validator:(v)=>int.tryParse(v??'')==null||int.parse(v!)<=0?'Harga harus angka positif':null),
 DropdownButtonFormField<String>(initialValue:cat,decoration:const InputDecoration(labelText:'Kategori'),items:cats.map((c)=>DropdownMenuItem(value:c,child:Text(c))).toList(),onChanged:(v)=>setD(()=>cat=v!)),
 TextFormField(controller:stock,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Stok (kosongkan = tidak dibatasi)'),validator:(v)=>(v==null||v.trim().isEmpty)?null:(int.tryParse(v.trim())==null||int.parse(v.trim())<0?'Stok harus angka ≥ 0':null)),
 TextFormField(controller:image,decoration:const InputDecoration(labelText:'Path gambar aset')),
 ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),ElevatedButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Simpan'))])));
 if(ok==true){try{await db.saveProduct(id:product?.id,name:name.text.trim(),category:cat,description:description.text.trim(),price:int.parse(price.text),image:image.text.trim(),stock:stock.text.trim().isEmpty?null:int.parse(stock.text.trim()));await _load();_snack('Data produk tersimpan.');}catch(e){_snack(_clean(e));}}
 name.dispose();description.dispose();price.dispose();image.dispose();stock.dispose();
 }
 void _adminOrders(){showModalBottomSheet(context:context,isScrollControlled:true,builder:(ctx)=>SizedBox(height:600,child:ListView(children:orders.map((o)=>ListTile(title:Text(o['nomor_pesanan'] as String),subtitle:Text('${o['nama_penerima']} • ${o['status']}'),trailing:PopupMenuButton<String>(onSelected:(v)async{final err=await db.updateOrderStatus(o['id_pesanan'] as int,v);await _load();if(ctx.mounted)Navigator.pop(ctx);_snack(err??'Status pesanan diperbarui.');},itemBuilder:(_)=>['Menunggu konfirmasi','Diproses','Dikirim','Selesai','Dibatalkan'].map((s)=>PopupMenuItem(value:s,child:Text(s))).toList()))).toList())));}
 void _search()async{final q=await showSearch<String?>(context:context,query:searchQuery,delegate:_ProductSearch(items));if(q!=null&&mounted)setState((){searchQuery=q.trim();tab=0;});}
 void _detail(Product p){showModalBottomSheet(context:context,isScrollControlled:true,builder:(ctx)=>SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
  Center(child:Image.asset(p.image,height:200,fit:BoxFit.contain,errorBuilder:(_,_,_)=>const Icon(Icons.image,size:80))),
  const SizedBox(height:12),
  Text(p.name,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),const SizedBox(height:4),
  Text(rupiah(p.price),style:const TextStyle(color:pink,fontSize:18,fontWeight:FontWeight.bold)),const SizedBox(height:4),
  Text('Kategori: ${p.category}${p.stock==null?'':' • Stok: ${p.stock}'}',style:const TextStyle(fontSize:12)),const SizedBox(height:8),
  Text(p.description),
  const SizedBox(height:16),SizedBox(width:double.infinity,child:ElevatedButton(onPressed:(p.stock!=null&&p.stock!<=0)?null:(){Navigator.pop(ctx);_add(p);},child:Text((p.stock!=null&&p.stock!<=0)?'Stok habis':'Tambahkan ke Keranjang')))
 ]))));}
}
class _ProductSearch extends SearchDelegate<String?>{
 final List<Product> products;_ProductSearch(this.products);
 @override List<Widget>? buildActions(BuildContext c)=>[IconButton(onPressed:()=>query='',icon:const Icon(Icons.clear))];
 @override Widget? buildLeading(BuildContext c)=>IconButton(onPressed:()=>close(c,null),icon:const Icon(Icons.arrow_back));
 @override void showResults(BuildContext c)=>close(c,query);
 @override Widget buildResults(BuildContext c)=>_results(c);
 @override Widget buildSuggestions(BuildContext c)=>_results(c);
 Widget _results(BuildContext c){
  final q=query.trim().toLowerCase();
  final r=q.isEmpty?products:products.where((p)=>p.name.toLowerCase().contains(q)||p.category.toLowerCase().contains(q)||p.description.toLowerCase().contains(q)).toList();
  if(r.isEmpty)return const Center(child:Text('Produk tidak ditemukan.'));
  return ListView(children:r.map((p)=>ListTile(
   leading:ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.asset(p.image,width:44,height:44,fit:BoxFit.cover,errorBuilder:(_,_,_)=>const Icon(Icons.image))),
   title:Text(p.name),subtitle:Text('${p.category} • ${rupiah(p.price)}'),
   onTap:()=>close(c,p.name))).toList());
 }
}