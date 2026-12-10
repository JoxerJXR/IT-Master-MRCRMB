import 'dart:convert';
import 'dart:io';
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:sqflite/sqflite.dart';
import 'cartridges.dart';
import 'knowledge_base.dart';
import 'knowledge_content.dart';

class KnowledgeHubPage extends StatefulWidget {
 const KnowledgeHubPage({super.key});
 @override State<KnowledgeHubPage> createState()=>_KnowledgeHubPageState();
}
class _KnowledgeHubPageState extends State<KnowledgeHubPage> {
 static const cats=['Windows 10/11','Astra Linux','Витакор','Программы СФР','1С','CryptoPro','СБИС','ФРМО','ФРМР','Контур','Сетевые проблемы','Принтеры и сканеры','Microsoft Office','Сочетания клавиш','Другое'];

 static String suggestedFaq(String category)=>switch(category){
  'Windows 10/11'=>'В: Где найти инструкцию для своей версии Windows?\\nО: Откройте Microsoft Learn и сверяйте выпуск и редакцию системы.\\n\\nВ: Почему окно или пункт меню отличается?\\nО: Проверьте выпуск Windows в Параметры → Система → О системе; шаги от другой версии могут отличаться.',
  'Astra Linux'=>'В: Где взять руководство для установленной редакции?\\nО: В официальном разделе документации выберите редакцию и версию, совпадающие с установленной системой.\\n\\nВ: Можно ли использовать команды от другой редакции?\\nО: Только после проверки совместимости по официальной документации.',
  'Витакор'=>'В: Где искать инструкцию по конкретному модулю?\\nО: В Vitacore Wiki выберите руководство для нужного рабочего места или модуля.\\n\\nВ: Будет ли инструкция работать без интернета?\\nО: Только если её текст, изображения и документы заранее сохранены локально в IT-Мастере.',
  'Программы СФР'=>'В: Где скачать актуальную программу?\\nО: Используйте официальный раздел ПО для работодателей на сайте СФР.\\n\\nВ: Почему отчёт не принимается?\\nО: Сверьте формат и версию программы с требованиями СФР; точный ответ зависит от текста ошибки и выпуска ПО.',
  '1С'=>'В: Где найти описание операции в конфигурации?\\nО: Откройте документацию 1С по «Зарплата и кадры государственного учреждения» и найдите нужный раздел.\\n\\nВ: Почему пункты меню отличаются?\\nО: Сверьте релиз конфигурации, редакцию и права пользователя.',
  'CryptoPro'=>'В: Где найти руководство для CryptoPro CSP 5.0?\\nО: На официальной странице продукта выберите документацию установленной версии.\\n\\nВ: Проверка подписи и штамп — одно и то же?\\nО: Нет. Криптографическая проверка подтверждает подпись, а визуальный штамп — отдельное отображение в документе или сервисе.',
  'СБИС'=>'В: Где найти инструкцию по нужному разделу?\\nО: В справке СБИС выберите конкретный продукт и операцию.\\n\\nВ: Почему интерфейс не совпадает?\\nО: Проверьте продукт, роль пользователя и актуальность статьи.',
  'ФРМО'=>'В: Где открыть официальное руководство ФРМО?\\nО: Перейдите по ссылке на материал ЕГИСЗ в карточке.\\n\\nВ: Почему нельзя изменить сведения?\\nО: Проверьте роль и полномочия пользователя; редактирование доступно не всем ролям.',
  'ФРМР'=>'В: Где найти порядок работы с карточкой сотрудника?\\nО: Используйте официальное руководство ФРМР на портале ЕГИСЗ.\\n\\nВ: Что сверить перед изменением основной должности?\\nО: Сверьте кадровые документы, даты события и статус записей; не прекращайте действующее совместительство без основания.',
  'Контур'=>'В: Где искать инструкцию по сервису?\\nО: В базе поддержки выберите конкретный продукт Контура, например Диадок или Экстерн.\\n\\nВ: Почему статья не подходит к моему кабинету?\\nО: У разных продуктов и ролей отдельные интерфейсы и руководства.',
  'Сетевые проблемы'=>'В: Почему компьютер подключён к сети, но сайты не открываются?\\nО: Сначала выясните, затронут один компьютер или несколько, затем сверяйте параметры подключения и DNS с документацией Windows.\\n\\nВ: Можно ли назначить IP вручную?\\nО: Только по утверждённой схеме сети; случайный адрес может вызвать конфликт.',
  'Принтеры и сканеры'=>'В: Где скачать драйвер?\\nО: На официальном сайте производителя выберите точную модель и версию ОС. Для Canon и Pantum нужны отдельные страницы поддержки.\\n\\nВ: Почему печать работает, а сканирование нет?\\nО: Компоненты печати и сканирования могут устанавливаться отдельно; проверьте комплект ПО для своей модели.',
  'Microsoft Office'=>'В: Где найти справку по Word или Excel?\\nО: Откройте официальный раздел Microsoft 365 и выберите приложение.\\n\\nВ: Почему формулы или команды отличаются?\\nО: Проверьте версию Office, язык интерфейса и региональные настройки.',
  'Сочетания клавиш'=>'В: Почему сочетание клавиш не срабатывает?\\nО: Проверьте раскладку, активное окно и возможное переназначение клавиш.\\n\\nВ: Где посмотреть полный список?\\nО: Откройте официальный список сочетаний Windows по ссылке в карточке.',
  _=>'В: Где искать проверенную инструкцию?\\nО: Используйте первоисточник, указанный в карточке, и выбирайте документ для конкретного продукта и версии.\\n\\nВ: Доступна ли карточка без интернета?\\nО: Сама карточка доступна локально; внешняя ссылка откроется только при наличии интернета.'
 };

 static const Map<String,Map<String,String>> officialSources={
 'Windows 10/11':{'name':'Microsoft Learn — Windows','url':'https://learn.microsoft.com/ru-ru/windows'},
 'Astra Linux':{'name':'Astra Linux — руководства пользователя','url':'https://registry.astralinux.ru/manuals/'},
 'Витакор':{'name':'Vitacore Wiki — руководство АРМ врача','url':'https://wiki.vitacore.ru/pages/viewpage.action?pageId=505250578'},
 'Программы СФР':{'name':'СФР — ПО проверки документов страхователей','url':'https://sfr.gov.ru/employers/general_information/software/software'},
 '1С':{'name':'1С: Зарплата и кадры государственного учреждения','url':'https://its.1c.ru/db/statehrmdoc/content/2/hdoc'},
 'CryptoPro':{'name':'КриптоПро CSP','url':'https://cryptopro.ru/products/csp'},
 'СБИС':{'name':'Saby/СБИС — официальная справка','url':'https://saby.ru/help/'},
 'ФРМО':{'name':'ЕГИСЗ — руководство пользователя ФРМО','url':'https://portal.egisz.rosminzdrav.ru/materials/423'},
 'ФРМР':{'name':'ЕГИСЗ — руководство пользователя ФРМР','url':'https://portal.egisz.rosminzdrav.ru/materials/425'},
 'Контур':{'name':'Контур — база знаний','url':'https://support.kontur.ru/'},
 'Сетевые проблемы':{'name':'Microsoft Learn — руководство по сетям Windows Server','url':'https://learn.microsoft.com/ru-ru/windows-server/networking/core-network-guide/core-network-guide-windows-server'},
 'Принтеры и сканеры':{'name':'Pantum — руководства; Canon — официальный портал','url':'https://www.pantum.ru/service-and-support/manual/'},
 'Microsoft Office':{'name':'Microsoft 365 — справка и обучение','url':'https://support.microsoft.com/ru-ru/microsoft-365/'},
 'Сочетания клавиш':{'name':'Microsoft — сочетания клавиш Windows','url':'https://support.microsoft.com/ru-ru/accessibility/windows/keyboard-shortcuts-in-windows'},
 'Другое':{'name':'Microsoft Support — справочный портал','url':'https://support.microsoft.com/ru-ru'}
 };

 final search=TextEditingController(); List<Map<String,Object?>> rows=[]; String category='Все разделы'; bool loading=true;
 Future<Database> get db=>CartridgeDatabase.instance.database;
 @override void initState(){super.initState();load();}
 @override void dispose(){search.dispose();super.dispose();}
 void msg(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 Future<void> load() async {
  setState(()=>loading=true); final d=await db;
  await d.execute('''CREATE TABLE IF NOT EXISTS knowledge_guides(id INTEGER PRIMARY KEY AUTOINCREMENT,category TEXT NOT NULL,title TEXT NOT NULL,summary TEXT NOT NULL DEFAULT '',body TEXT NOT NULL DEFAULT '',shortcuts TEXT NOT NULL DEFAULT '',images TEXT NOT NULL DEFAULT '[]',source_url TEXT NOT NULL DEFAULT '',source_name TEXT NOT NULL DEFAULT '',source_checked_at TEXT NOT NULL DEFAULT '',guide_version TEXT NOT NULL DEFAULT '',attachments TEXT NOT NULL DEFAULT '[]',updated_at TEXT NOT NULL)''');
  Future<void> addColumn(String sql) async { try { await d.execute(sql); } catch (_) { /* column already exists */ } }
  await addColumn("ALTER TABLE knowledge_guides ADD COLUMN source_url TEXT NOT NULL DEFAULT ''");
  await addColumn("ALTER TABLE knowledge_guides ADD COLUMN source_name TEXT NOT NULL DEFAULT ''");
  await addColumn("ALTER TABLE knowledge_guides ADD COLUMN source_checked_at TEXT NOT NULL DEFAULT ''");
  await addColumn("ALTER TABLE knowledge_guides ADD COLUMN guide_version TEXT NOT NULL DEFAULT ''");
  await addColumn("ALTER TABLE knowledge_guides ADD COLUMN attachments TEXT NOT NULL DEFAULT '[]'");
  await addColumn("ALTER TABLE knowledge_guides ADD COLUMN faq TEXT NOT NULL DEFAULT ''");
  await d.delete('knowledge_guides', where: "summary = ?", whereArgs: ['Стартовая инструкция — дополните под вашу версию программы.']);
  await d.update('knowledge_guides', {
    'title': 'Витакор — официальная база знаний',
    'summary': 'Источник официальной документации. Офлайн-материалы добавляются в приложение отдельно.',
    'body': 'Официальная база знаний Vitacore доступна по ссылке ниже. Содержимое веб-сайта не считается офлайн-инструкцией: чтобы материал был доступен без интернета, его необходимо сохранить в IT-Мастере как отдельную локальную инструкцию с текстом и изображениями.\n\nВ этом разделе будут размещаться проверенные пошаговые руководства по конкретным операциям Витакор. Общие диагностические чек-листы не заменяют такие руководства.',
    'source_url': 'https://wiki.vitacore.ru/',
    'updated_at': DateTime.now().toIso8601String(),
  }, where: "category = ? AND title LIKE ?", whereArgs: ['Витакор', '%первичная проверка%']);

  // Для каждого раздела создаётся карточка официального источника с FAQ.
  // Она честно помечена как справочная: полноценные пошаговые офлайн-руководства добавляются отдельно.
  for(final entry in officialSources.entries){
    await d.update('knowledge_guides',{'source_url':entry.value['url'],'source_name':entry.value['name'],'source_checked_at':'2026-12-10'},where:'category=? AND (source_url IS NULL OR source_url = ?)',whereArgs:[entry.key,'']);
    await d.update('knowledge_guides',{'faq':suggestedFaq(entry.key)},where:'category=? AND (faq IS NULL OR faq = ?)',whereArgs:[entry.key,'']);
    final count=await d.rawQuery('SELECT COUNT(*) AS n FROM knowledge_guides WHERE category=?',[entry.key]);
    if((count.first['n'] as int? ?? 0)==0){
      await d.insert('knowledge_guides',{
        'category':entry.key,
        'title':'Официальный источник и частые вопросы',
        'summary':'Ссылка на документацию и базовые ответы. Это не заменяет локальное пошаговое руководство.',
        'body':'Официальный источник: ${entry.value['name']}.\\n\\nОткройте ссылку «Первоисточник» для получения полной документации. Для работы без интернета в этом разделе необходимо сохранить отдельные пошаговые инструкции, скриншоты и необходимые документы. Сама ссылка не является офлайн-копией.',
        'faq':suggestedFaq(entry.key),
        'source_url':entry.value['url'],
        'source_name':entry.value['name'],
        'source_checked_at':'2026-12-10',
        'guide_version':'Справочная карточка 1.0',
        'updated_at':DateTime.now().toIso8601String()
      });
    }
  }


  // Локальный комплект стартовых инструкций. Добавляем только отсутствующие карточки,
  // не перезаписывая пользовательские правки при каждом открытии базы.
  for(final guide in KnowledgeOfflineContent.guides){
    final exists=await d.query('knowledge_guides',columns:['id'],where:'category=? AND title=?',whereArgs:[guide['category'],guide['title']],limit:1);
    if(exists.isEmpty){
      await d.insert('knowledge_guides',{
        ...guide,
        'shortcuts':'',
        'images':'[]',
        'attachments':'[]',
        'updated_at':DateTime.now().toIso8601String()
      });
    }
  }

  rows=await d.query('knowledge_guides',orderBy:'category,title'); if(mounted)setState(()=>loading=false);
 }
 List<Map<String,Object?>> get filtered {final q=search.text.toLowerCase();return rows.where((r)=>(category=='Все разделы'||r['category']==category)&&((r['category']??'').toString()+' '+(r['title']??'').toString()+' '+(r['summary']??'').toString()+' '+(r['body']??'').toString()+' '+(r['faq']??'').toString()+' '+(r['shortcuts']??'').toString()).toLowerCase().contains(q)).toList();}
 List<Map<String,dynamic>> images(Map<String,Object?> r){try{return List<Map<String,dynamic>>.from(jsonDecode((r['images']??'[]').toString()));}catch(_){return [];}}
 List<Map<String,dynamic>> attachments(Map<String,Object?> r){try{return List<Map<String,dynamic>>.from(jsonDecode((r['attachments']??'[]').toString()));}catch(_){return [];}}
 Future<void> openAttachment(Map<String,dynamic> a) async {
  var path=(a['path']??'').toString();var f=File(path);
  if(!await f.exists() && a['data']!=null){
    final dir=await getTemporaryDirectory();final name=(a['name']??'document.bin').toString().replaceAll(RegExp(r'[^A-Za-zА-Яа-я0-9._-]+'),'_');
    f=File(p.join(dir.path,'restored_'+DateTime.now().microsecondsSinceEpoch.toString()+'_'+name));
    await f.writeAsBytes(base64Decode(a['data'].toString()),flush:true);path=f.path;
  }
  if(!await f.exists()){msg('Файл не найден и в резервной копии нет его содержимого.');return;}
  await SharePlus.instance.share(ShareParams(files:[XFile(f.path)],text:(a['name']??p.basename(path)).toString()));
 }
 Future<void> edit([Map<String,Object?>? old])async{
  final initialCategory=(old?['category']??cats.first).toString();
  final source=officialSources[initialCategory]??officialSources['Другое']!;
  final title=TextEditingController(text:(old?['title']??'').toString()),summary=TextEditingController(text:(old?['summary']??'').toString()),body=TextEditingController(text:(old?['body']??'').toString()),faq=TextEditingController(text:(old?['faq']??'').toString()),shortcuts=TextEditingController(text:(old?['shortcuts']??'').toString()),sourceUrl=TextEditingController(text:(old?['source_url']??source['url']!).toString()),sourceName=TextEditingController(text:(old?['source_name']??source['name']!).toString()),sourceChecked=TextEditingController(text:(old?['source_checked_at']??'').toString()),guideVersion=TextEditingController(text:(old?['guide_version']??'').toString());
  final catController=TextEditingController(text:(old?['category']??cats.first).toString());final pics=old==null?<Map<String,dynamic>>[]:images(old);
  final files=<Map<String,dynamic>>[];
  if(old!=null){try{files.addAll(List<Map<String,dynamic>>.from(jsonDecode((old['attachments']??'[]').toString())));}catch(_){}}
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(title:Text(old==null?'Новая инструкция':'Редактировать'),
   content:SizedBox(width:560,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    TextField(controller:catController,decoration:const InputDecoration(labelText:'Категория',hintText:'Можно указать собственную категорию')),
    TextField(controller:title,decoration:const InputDecoration(labelText:'Название')),TextField(controller:summary,decoration:const InputDecoration(labelText:'Краткое описание')),
    TextField(controller:body,minLines:5,maxLines:12,decoration:const InputDecoration(labelText:'Пошаговая инструкция',border:OutlineInputBorder())),
    TextField(controller:faq,minLines:4,maxLines:10,decoration:const InputDecoration(labelText:'Частые вопросы и ответы (FAQ)',hintText:'В: ...\\nО: ...',border:OutlineInputBorder())),
    TextField(controller:shortcuts,minLines:2,maxLines:6,decoration:const InputDecoration(labelText:'Сочетания клавиш',border:OutlineInputBorder())),
    TextField(controller:sourceUrl,decoration:const InputDecoration(labelText:'Ссылка на первоисточник',hintText:'https://...',border:OutlineInputBorder()),keyboardType:TextInputType.url),
    TextField(controller:sourceName,decoration:const InputDecoration(labelText:'Название официального источника')),
    TextField(controller:sourceChecked,decoration:const InputDecoration(labelText:'Дата проверки источника',hintText:'ГГГГ-ММ-ДД')),
    TextField(controller:guideVersion,decoration:const InputDecoration(labelText:'Версия инструкции / программы')),
    Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:()async{
      final picked=await FilePicker.platform.pickFiles(type:FileType.any,allowMultiple:true,withData:true);
      if(picked==null)return;
      final dir=await getApplicationDocumentsDirectory();final folder=Directory(p.join(dir.path,'knowledge_attachments'));await folder.create(recursive:true);
      for(final f in picked.files){final bytes=f.bytes??(f.path==null?null:await File(f.path!).readAsBytes());if(bytes==null)continue;
        final safe=p.basename(f.name).replaceAll(RegExp(r'[^A-Za-zА-Яа-я0-9._-]+'),'_');
        final dest=File(p.join(folder.path,DateTime.now().microsecondsSinceEpoch.toString()+'_'+safe));
        await dest.writeAsBytes(bytes,flush:true);
        files.add({'path':dest.path,'name':f.name,'size':bytes.length,'extension':p.extension(f.name).toLowerCase(),'source':'imported','data':base64Encode(bytes)});
      }refresh((){});
    },icon:const Icon(Icons.attach_file),label:Text('Добавить PDF / DOC / другие файлы ('+files.length.toString()+')'))),
    ...files.asMap().entries.map((e)=>ListTile(title:Text((e.value['name']??'Файл').toString()),subtitle:Text('${e.value['size']??0} байт · локально'),trailing:IconButton(icon:const Icon(Icons.delete),onPressed:()=>refresh(()=>files.removeAt(e.key))))),
    Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:()async{final picked=await FilePicker.platform.pickFiles(type:FileType.image,allowMultiple:true,withData:true);if(picked==null)return;final dir=await getApplicationDocumentsDirectory();final folder=Directory(p.join(dir.path,'knowledge_images'));await folder.create(recursive:true);for(final f in picked.files){final b=f.bytes??(f.path==null?null:await File(f.path!).readAsBytes());if(b==null)continue;final dest=File(p.join(folder.path,DateTime.now().microsecondsSinceEpoch.toString()+'_'+p.basename(f.name)));await dest.writeAsBytes(b,flush:true);pics.add({'path':dest.path,'data':base64Encode(b),'caption':f.name,'hint':''});}refresh((){});},icon:const Icon(Icons.add_photo_alternate),label:Text('Добавить скриншоты ('+pics.length.toString()+')'))),
    ...pics.asMap().entries.map((e)=>ListTile(title:Text(p.basename(e.value['path']??'')),subtitle:Text((e.value['hint']??'').toString()),onTap:()async{final h=TextEditingController(text:(e.value['hint']??'').toString());final c=TextEditingController(text:(e.value['caption']??'').toString());await showDialog<void>(context:ctx,builder:(d)=>AlertDialog(title:const Text('Подпись скриншота'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:c,decoration:const InputDecoration(labelText:'Подпись')),TextField(controller:h,decoration:const InputDecoration(labelText:'Куда нажать / что выделено'))]),actions:[FilledButton(onPressed:(){pics[e.key]['caption']=c.text;pics[e.key]['hint']=h.text;Navigator.pop(d);refresh((){});},child:const Text('Сохранить'))]));},trailing:IconButton(icon:const Icon(Icons.delete),onPressed:()=>refresh(()=>pics.removeAt(e.key))))),
    const Text('Изображения открываются с увеличением. Для стрелок и рамок прикрепляйте заранее размеченный скриншот; поле «Куда нажать» попадёт в инструкцию и PDF.',style:TextStyle(fontSize:12))
   ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Отмена')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Сохранить'))])));
  if(ok==true&&title.text.trim().isNotEmpty){final d=await db;final data={'category':(catController.text.trim().isEmpty?'Другое':catController.text.trim()),'title':title.text.trim(),'summary':summary.text.trim(),'body':body.text.trim(),'faq':faq.text.trim().isEmpty?suggestedFaq(catController.text.trim()):faq.text.trim(),'shortcuts':shortcuts.text.trim(),'images':jsonEncode(pics),'source_url':sourceUrl.text.trim(),'source_name':sourceName.text.trim(),'source_checked_at':sourceChecked.text.trim(),'guide_version':guideVersion.text.trim(),'attachments':jsonEncode(files),'updated_at':DateTime.now().toIso8601String()};if(old==null){await d.insert('knowledge_guides',data);}else{await d.update('knowledge_guides',data,where:'id=?',whereArgs:[old['id']]);}await load();}
  title.dispose();summary.dispose();body.dispose();shortcuts.dispose();sourceUrl.dispose();sourceName.dispose();sourceChecked.dispose();guideVersion.dispose();faq.dispose();catController.dispose();
 }
 Future<void> remove(Map<String,Object?> r)async{final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Удалить инструкцию?'),content:Text(r['title'].toString()),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Отмена')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Удалить'))]));if(yes==true){await(await db).delete('knowledge_guides',where:'id=?',whereArgs:[r['id']]);await load();}}
 Future<Uint8List> pdf(Map<String,Object?> r)async{final fd=await rootBundle.load('assets/fonts/DejaVuSans.ttf');final font=pw.Font.ttf(fd);final doc=pw.Document();final content=<pw.Widget>[pw.Text(r['title'].toString(),style:pw.TextStyle(font:font,fontSize:19,fontWeight:pw.FontWeight.bold)),pw.SizedBox(height:8),pw.Text('Раздел: '+r['category'].toString(),style:pw.TextStyle(font:font,fontSize:10)),if((r['source_url']??'').toString().isNotEmpty)pw.Text('Источник: '+r['source_url'].toString(),style:pw.TextStyle(font:font,fontSize:9)),pw.Divider()];for(final line in (r['body']??'').toString().split('\n')){content.add(pw.Padding(padding:const pw.EdgeInsets.only(bottom:6),child:pw.Text(line,style:pw.TextStyle(font:font,fontSize:10))));}final faqText=(r['faq']??'').toString();if(faqText.trim().isNotEmpty){content.add(pw.SizedBox(height:12));content.add(pw.Text('Частые вопросы и ответы',style:pw.TextStyle(font:font,fontSize:14,fontWeight:pw.FontWeight.bold)));for(final line in faqText.replaceAll(r'\n','\n').split('\n')){content.add(pw.Padding(padding:const pw.EdgeInsets.only(bottom:5),child:pw.Text(line,style:pw.TextStyle(font:font,fontSize:10))));}}final keys=(r['shortcuts']??'').toString();if(keys.isNotEmpty){content.add(pw.Text('Сочетания клавиш',style:pw.TextStyle(font:font,fontSize:14,fontWeight:pw.FontWeight.bold)));for(final line in keys.split('\n')){content.add(pw.Text(line,style:pw.TextStyle(font:font,fontSize:10)));}}for(final im in images(r)){final f=File(im['path']);if(im['data']==null&&!(await f.exists()))continue;content.addAll([pw.SizedBox(height:12),pw.Text((im['caption']??'').toString(),style:pw.TextStyle(font:font,fontSize:11)),if((im['hint']??'').toString().isNotEmpty)pw.Text('Куда нажать: '+im['hint'].toString(),style:pw.TextStyle(font:font,fontSize:10,color:PdfColors.blue800)),pw.Image(pw.MemoryImage(im['data']!=null?base64Decode(im['data']):await f.readAsBytes()),height:300,fit:pw.BoxFit.contain)]);}doc.addPage(pw.MultiPage(pageFormat:PdfPageFormat.a4,theme:pw.ThemeData.withFont(base:font),header:(c)=>pw.Align(alignment:pw.Alignment.centerRight,child:pw.Text('IT-Мастер · База знаний',style:pw.TextStyle(font:font,fontSize:8))),footer:(c)=>pw.Center(child:pw.Text('Страница '+c.pageNumber.toString(),style:pw.TextStyle(font:font,fontSize:8))),build:(_)=>content));return Uint8List.fromList(await doc.save());}
 String fileName(Map<String,Object?> r)=>r['title'].toString().replaceAll(RegExp(r'[^A-Za-zА-Яа-я0-9_-]+'),'_');
 Future<File> export(Map<String,Object?> r)async{final b=await pdf(r);final d=await getApplicationDocumentsDirectory();final dir=Directory(p.join(d.path,'knowledge_exports'));await dir.create(recursive:true);final f=File(p.join(dir.path,fileName(r)+'.pdf'));await f.writeAsBytes(b,flush:true);return f;}
 Future<void> download(Map<String,Object?> r)async{final b=await pdf(r);final path=await FilePicker.platform.saveFile(fileName:fileName(r)+'.pdf',type:FileType.custom,allowedExtensions:['pdf'],bytes:b);if(path!=null)msg('PDF сохранён.');}
 Future<void> share(Map<String,Object?> r)async{final f=await export(r);await SharePlus.instance.share(ShareParams(files:[XFile(f.path)],text:r['title'].toString()));}
   Future<void> printGuide(Map<String,Object?> r) async {
    final bytes = await pdf(r);
    await Printing.layoutPdf(onLayout: (_) async => bytes, name: '${r['title']}.pdf');
  }

  void openImage(Map<String,dynamic> im) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: const Text('Скриншот')),
      body: Center(child: InteractiveViewer(
        minScale: .5, maxScale: 6,
        child: im['data'] != null ? Image.memory(base64Decode(im['data'])) : Image.file(File(im['path'])),
      )),
      bottomNavigationBar: Container(
        color: Colors.black, padding: const EdgeInsets.all(12),
        child: Text('${(im['caption'] ?? '').toString()}\\n${(im['hint'] ?? '').toString()}', style: const TextStyle(color: Colors.white)),
      ),
    )));
  }

  void showGuide(Map<String,Object?> r) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(
      appBar: AppBar(
        title: const Text('Инструкция'),
        actions: [
          IconButton(onPressed: () => edit(r), icon: const Icon(Icons.edit)),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'pdf') download(r);
              if (v == 'share') share(r);
              if (v == 'print') printGuide(r);
              if (v == 'delete') remove(r);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'pdf', child: Text('Скачать PDF')),
              PopupMenuItem(value: 'share', child: Text('Поделиться')),
              PopupMenuItem(value: 'print', child: Text('Печать')),
              PopupMenuItem(value: 'delete', child: Text('Удалить')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(r['category'].toString()),
          Text(r['title'].toString(), style: Theme.of(context).textTheme.headlineSmall),
          Card(child: ListTile(leading: Icon(r['title'].toString() == 'Официальный источник и частые вопросы' ? Icons.info_outline : Icons.offline_pin, color: r['title'].toString() == 'Официальный источник и частые вопросы' ? null : Colors.green), title: Text(r['title'].toString() == 'Официальный источник и частые вопросы' ? 'Справочная карточка' : 'Офлайн-инструкция'), subtitle: Text(r['title'].toString() == 'Официальный источник и частые вопросы' ? 'Описание и FAQ сохранены локально. Полная документация по ссылке требует интернета.' : 'Текст и ответы сохранены в локальной базе приложения. Внешние ссылки открываются только при наличии интернета.'))),
          if ((r['source_url'] ?? '').toString().trim().isNotEmpty)
            Card(child: ListTile(
              leading: const Icon(Icons.public),
              title: const Text('Первоисточник'),
              subtitle: SelectableText(r['source_url'].toString()),
              trailing: IconButton(
                tooltip: 'Открыть источник',
                icon: const Icon(Icons.open_in_new),
                onPressed: () async {
                  final uri = Uri.tryParse(r['source_url'].toString());
                  if (uri == null) { msg('Некорректная ссылка'); return; }
                  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
                  if (!opened) msg('Не удалось открыть ссылку');
                },
              ),
            )),
          if ((r['source_name']??'').toString().isNotEmpty || (r['source_checked_at']??'').toString().isNotEmpty || (r['guide_version']??'').toString().isNotEmpty)
            Card(child: ListTile(leading:const Icon(Icons.verified_outlined),title:Text((r['source_name']??'Источник не указан').toString()),subtitle:Text('Проверено: ${r['source_checked_at']??'не указано'} · Версия: ${r['guide_version']??'не указана'}'))),
          const Divider(),
          ...(r['body'] ?? '').toString().replaceAll(r'\n','\n').split('\n').map((line) => Padding(
            padding: const EdgeInsets.only(bottom: 8), child: Text(line),
          )),
          if ((r['faq'] ?? '').toString().trim().isNotEmpty) ...[
            Text('Частые вопросы и ответы', style: Theme.of(context).textTheme.titleLarge),
            ...((r['faq'] ?? '').toString().replaceAll(r'\n','\n').split('\n').map((line) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(line)))),
          ],
          if ((r['shortcuts'] ?? '').toString().isNotEmpty) ...[
            Text('Сочетания клавиш', style: Theme.of(context).textTheme.titleLarge),
            ...((r['shortcuts'] ?? '').toString().split('\\n').map((line) => Card(
              child: Padding(padding: const EdgeInsets.all(8), child: Text(line)),
            ))),
          ],
          if (attachments(r).isNotEmpty) ...[
            Text('Локальные документы',style:Theme.of(context).textTheme.titleLarge),
            ...attachments(r).map((a)=>Card(child:ListTile(leading:const Icon(Icons.description_outlined),title:Text((a['name']??'Документ').toString()),subtitle:const Text('Сохранён на устройстве · доступен без интернета'),trailing:IconButton(icon:const Icon(Icons.share),onPressed:()=>openAttachment(a)),onTap:()=>openAttachment(a)))),
          ],
          ...images(r).map((im) => Card(
            child: InkWell(
              onTap: () => openImage(im),
              child: Column(children: [
                im['data'] != null
                  ? Image.memory(base64Decode(im['data']), height: 180, width: double.infinity, fit: BoxFit.contain)
                  : Image.file(File(im['path']), height: 180, width: double.infinity, fit: BoxFit.contain),
                Text((im['caption'] ?? '').toString()),
                Text((im['hint'] ?? '').toString()),
                const Text('Нажмите для увеличения'),
              ]),
            ),
          )),
          Wrap(spacing: 8, children: [
            OutlinedButton.icon(onPressed: () => download(r), icon: const Icon(Icons.download), label: const Text('PDF')),
            OutlinedButton.icon(onPressed: () => share(r), icon: const Icon(Icons.share), label: const Text('Поделиться')),
            FilledButton.icon(onPressed: () => printGuide(r), icon: const Icon(Icons.print), label: const Text('Печать')),
          ]),
        ],
      ),
    )));
  }

  @override
  Widget build(BuildContext context) {
    final categoryNames = <String>{
      'Все разделы',
      ...cats,
      ...rows.map((r) => r['category'].toString()),
    }.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('База знаний IT-Мастер'),
        actions: [
          IconButton(
            tooltip: 'Прежние инструкции Canon, Pantum и RJ45',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KnowledgeBasePage())),
            icon: const Icon(Icons.archive_outlined),
          ),
          IconButton(onPressed: load, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => edit(), icon: const Icon(Icons.add), label: const Text('Добавить'),
      ),
      body: loading ? const Center(child: CircularProgressIndicator()) : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: search, onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Поиск по программам и ошибкам',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: categoryNames.map((c) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(c), selected: category == c,
                  onSelected: (_) => setState(() => category = c),
                ),
              )).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Align(alignment: Alignment.centerLeft, child: Text('${filtered.length} инструкций')),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (ctx, i) {
                final r = filtered[i];
                return Card(
                  elevation: 0,
                  child: ListTile(
                    leading: const Icon(Icons.menu_book),
                    title: Text(r['title'].toString()),
                    subtitle: Text('${r['category']}\\n${r['summary']}'),
                    isThreeLine: true,
                    onTap: () => showGuide(r),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'edit') edit(r);
                        if (v == 'delete') remove(r);
                        if (v == 'pdf') download(r);
                        if (v == 'share') share(r);
                        if (v == 'print') printGuide(r);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Редактировать')),
                        PopupMenuItem(value: 'pdf', child: Text('Скачать PDF')),
                        PopupMenuItem(value: 'share', child: Text('Поделиться')),
                        PopupMenuItem(value: 'print', child: Text('Печать')),
                        PopupMenuItem(value: 'delete', child: Text('Удалить')),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
