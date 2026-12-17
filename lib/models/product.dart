
class Product {
 final int id, price; final String name,category,image,description; final int? stock;
 const Product({required this.id,required this.price,required this.name,required this.category,required this.image,required this.description,this.stock});
 factory Product.fromMap(Map<String,Object?> m)=>Product(id:m['id'] as int,price:m['price'] as int,name:m['name'] as String,category:m['category'] as String,image:m['image'] as String,description:m['description'] as String,stock:m['stock'] as int?);
}
String rupiah(int n){final s=n.toString();final b=StringBuffer();for(var i=0;i<s.length;i++){b.write(s[i]);if((s.length-i-1)%3==0&&i<s.length-1)b.write('.');}return 'Rp${b.toString()}';}
