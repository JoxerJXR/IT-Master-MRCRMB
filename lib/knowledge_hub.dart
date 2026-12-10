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

class KnowledgeHubPage extends StatefulWidget {
 const KnowledgeHubPage({super.key});
 @override State<KnowledgeHubPage> createState()=>_KnowledgeHubPageState();
}
class _KnowledgeHubPageState extends State<KnowledgeHubPage> {
 static const cats=['Windows 10/11','Astra Linux','Витакор','Программы СФР','1С','CryptoPro','СБИС','ФРМО','ФРМР','Контур','Сетевые проблемы','Принтеры и сканеры','Microsoft Office','Сочетания клавиш','Другое'];
 final search=TextEditingController(); List<Map<String,Object?>> rows=[]; String category='Все разделы'; bool loading=true;
 Future<Database> get db=>CartridgeDatabase.instance.database;
 @override void initState(){super.initState();load();}
 @override void dispose(){search.dispose();super.dispose();}
 void msg(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 Future<void> load() async {
  setState(()=>loading=true); final d=await db;
  await d.execute('''CREATE TABLE IF NOT EXISTS knowledge_guides(id INTEGER PRIMARY KEY AUTOINCREMENT,category TEXT NOT NULL,title TEXT NOT NULL,summary TEXT NOT NULL DEFAULT '',body TEXT NOT NULL DEFAULT '',shortcuts TEXT NOT NULL DEFAULT '',images TEXT NOT NULL DEFAULT '[]',source_url TEXT NOT NULL DEFAULT '',updated_at TEXT NOT NULL)''');
  try { await d.execute("ALTER TABLE knowledge_guides ADD COLUMN source_url TEXT NOT NULL DEFAULT ''"); } catch (_) { /* already migrated */ }
  await d.update('knowledge_guides', {
    'title': 'Витакор — официальная база знаний',
    'summary': 'Источник официальной документации. Офлайн-материалы добавляются в приложение отдельно.',
    'body': 'Официальная база знаний Vitacore доступна по ссылке ниже. Содержимое веб-сайта не считается офлайн-инструкцией: чтобы материал был доступен без интернета, его необходимо сохранить в IT-Мастере как отдельную локальную инструкцию с текстом и изображениями.\n\nВ этом разделе будут размещаться проверенные пошаговые руководства по конкретным операциям Витакор. Общие диагностические чек-листы не заменяют такие руководства.',
    'source_url': 'https://wiki.vitacore.ru/',
    'updated_at': DateTime.now().toIso8601String(),
  }, where: "category = ? AND title LIKE ?", whereArgs: ['Витакор', '%первичная проверка%']);
  final n=Sqflite.firstIntValue(await d.rawQuery('SELECT COUNT(*) FROM knowledge_guides'))??0;
  if(n==0){final seeds=[
   ['Astra Linux','Astra Linux — первичная диагностика','1. Уточните редакцию и версию.\n2. Проверьте питание, сеть, IP, маску, шлюз и DNS.\n3. Проверьте доступность сервера.\n4. Проверьте дату и время.\n5. Запишите точный текст ошибки. Не меняйте системные политики без согласования.'],
   ['Витакор','Витакор — первичная проверка','1. Уточните модуль и версию.\n2. Проверьте, повторяется ли ошибка у других пользователей.\n3. Проверьте доступность сервера и сети.\n4. Проверьте учётную запись и роль.\n5. Сохраните журнал и скриншот. Не удаляйте рабочую базу без резервной копии.'],
   ['Программы СФР','Программы СФР — ошибка подписи','1. Уточните программу, версию и полный код ошибки.\n2. Проверьте дату и время.\n3. Проверьте срок сертификата и доступность закрытого ключа.\n4. Проверьте обновления и компоненты.\n5. Сохраните протокол. Не передавайте закрытые ключи и PIN-коды.'],
   ['1С','1С — не запускается база','1. Определите, не запускается платформа или конкретная база.\n2. Проверьте сервер или файловую папку.\n3. Проверьте сеть и свободное место.\n4. Запишите версию платформы, конфигурации и текст ошибки.\n5. Перед исправлением создайте проверенную резервную копию.'],
   ['CryptoPro','CryptoPro CSP — сертификат не отображается','1. Проверьте версию CSP и лицензию.\n2. Откройте Сервис → Просмотреть сертификаты в контейнере.\n3. Проверьте доступность контейнера и срок сертификата.\n4. Проверьте цепочку доверия, браузер и расширение.\n5. Запишите код ошибки. Не отправляйте закрытый ключ и PIN токена.'],
   ['СБИС','СБИС — не удаётся подписать документ','1. Проверьте организацию и учётную запись.\n2. Проверьте сертификат и CryptoPro.\n3. Проверьте срок сертификата и полномочия подписанта.\n4. Проверьте обязательные поля, дату и сеть.\n5. Сохраните протокол и текст ошибки.'],
   ['ФРМО','ФРМО — ошибки доступа и заполнения','1. Уточните раздел и операцию.\n2. Проверьте браузер, учётную запись, роль и права.\n3. Проверьте обязательные поля, даты и справочники.\n4. Зафиксируйте текст ошибки. Не публикуйте персональные данные пациентов и сотрудников.'],
   ['ФРМР','ФРМР — проблемы с должностями','1. Проверьте карточку работника и организацию.\n2. Уточните основную должность и совместительство.\n3. Проверьте даты начала и окончания.\n4. Сверьте тип должности с доступными значениями текущей версии.\n5. Если нужного типа нет, не выбирайте неверный вариант — обратитесь к поддержке.'],
   ['Контур','Контур — ошибки входа и подписи','1. Проверьте сервис и организацию.\n2. Проверьте срок сертификата и наличие ключа.\n3. Проверьте CryptoPro, браузер и расширение.\n4. Проверьте дату и время.\n5. Сохраните точный текст ошибки. Не отправляйте закрытый ключ и коды подтверждения.'],
   ['Сочетания клавиш','Windows — основные сочетания','Win+E — Проводник\nWin+R — Выполнить\nWin+I — Параметры\nWin+D — рабочий стол\nWin+L — блокировка\nAlt+Tab — переключение окон\nCtrl+Shift+Esc — Диспетчер задач\nWin+Shift+S — фрагмент экрана\nWin+P — режим вывода\nCtrl+C / Ctrl+V / Ctrl+X — копировать / вставить / вырезать\nCtrl+Z — отмена\nF2 — переименовать'],
   ['Сочетания клавиш','Браузеры — полезные сочетания','Ctrl+L — адресная строка\nCtrl+T — новая вкладка\nCtrl+W — закрыть вкладку\nCtrl+Shift+T — восстановить вкладку\nCtrl+H — история\nCtrl+J — загрузки\nCtrl+F — поиск на странице\nCtrl+плюс/минус — масштаб\nCtrl+0 — 100%\nF5 — обновить страницу'],
   ['Сетевые проблемы','Нет доступа к SMB-папке','1. Проверьте IP и подсеть.\n2. Проверьте доступность сервера по имени и IP.\n3. Откройте UNC-путь \\\\\\\\СЕРВЕР\\\\ПАПКА.\n4. Проверьте права общего доступа и NTFS.\n5. Проверьте TCP 445 и сохранённые учётные данные. Не отключайте брандмауэр полностью и не включайте SMB1 без необходимости.'],
   ['Принтеры и сканеры','Принтер виден, но не печатает','1. Проверьте принтер по умолчанию и режим «Работать автономно».\n2. Очистите зависшую очередь.\n3. Перезапустите службу Диспетчер печати.\n4. Проверьте IP и TCP/IP-порт.\n5. Проверьте драйвер точной модели.\n6. Распечатайте тестовую страницу.'],
   ['Microsoft Office','Office — документ не открывается','1. Создайте копию файла.\n2. Проверьте права чтения и блокировку файла.\n3. Используйте Файл → Открыть → Обзор → Открыть и восстановить, если команда доступна.\n4. Запустите приложение в безопасном режиме.\n5. При необходимости выполните восстановление Office.']
  ]; for(final s in seeds){await d.insert('knowledge_guides',{'category':s[0],'title':s[1],'body':s[2],'summary':'Стартовая инструкция — дополните под вашу версию программы.','shortcuts':'','images':'[]','updated_at':DateTime.now().toIso8601String()});}}
  rows=await d.query('knowledge_guides',orderBy:'category,title'); if(mounted)setState(()=>loading=false);
 }
 List<Map<String,Object?>> get filtered {final q=search.text.toLowerCase();return rows.where((r)=>(category=='Все разделы'||r['category']==category)&&((r['category']??'').toString()+' '+(r['title']??'').toString()+' '+(r['summary']??'').toString()+' '+(r['body']??'').toString()+' '+(r['shortcuts']??'').toString()).toLowerCase().contains(q)).toList();}
 List<Map<String,dynamic>> images(Map<String,Object?> r){try{return List<Map<String,dynamic>>.from(jsonDecode((r['images']??'[]').toString()));}catch(_){return [];}}
 Future<void> edit([Map<String,Object?>? old])async{
  final title=TextEditingController(text:(old?['title']??'').toString()),summary=TextEditingController(text:(old?['summary']??'').toString()),body=TextEditingController(text:(old?['body']??'').toString()),shortcuts=TextEditingController(text:(old?['shortcuts']??'').toString()),sourceUrl=TextEditingController(text:(old?['source_url']??'').toString());
  final catController=TextEditingController(text:(old?['category']??cats.first).toString());final pics=old==null?<Map<String,dynamic>>[]:images(old);
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(title:Text(old==null?'Новая инструкция':'Редактировать'),
   content:SizedBox(width:560,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    TextField(controller:catController,decoration:const InputDecoration(labelText:'Категория',hintText:'Можно указать собственную категорию')),
    TextField(controller:title,decoration:const InputDecoration(labelText:'Название')),TextField(controller:summary,decoration:const InputDecoration(labelText:'Краткое описание')),
    TextField(controller:body,minLines:5,maxLines:12,decoration:const InputDecoration(labelText:'Пошаговая инструкция',border:OutlineInputBorder())),
    TextField(controller:shortcuts,minLines:2,maxLines:6,decoration:const InputDecoration(labelText:'Сочетания клавиш',border:OutlineInputBorder())),
    TextField(controller:sourceUrl,decoration:const InputDecoration(labelText:'Ссылка на первоисточник',hintText:'https://...',border:OutlineInputBorder()),keyboardType:TextInputType.url),
    Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:()async{final picked=await FilePicker.platform.pickFiles(type:FileType.image,allowMultiple:true,withData:true);if(picked==null)return;final dir=await getApplicationDocumentsDirectory();final folder=Directory(p.join(dir.path,'knowledge_images'));await folder.create(recursive:true);for(final f in picked.files){final b=f.bytes??(f.path==null?null:await File(f.path!).readAsBytes());if(b==null)continue;final dest=File(p.join(folder.path,DateTime.now().microsecondsSinceEpoch.toString()+'_'+p.basename(f.name)));await dest.writeAsBytes(b,flush:true);pics.add({'path':dest.path,'data':base64Encode(b),'caption':f.name,'hint':''});}refresh((){});},icon:const Icon(Icons.add_photo_alternate),label:Text('Добавить скриншоты ('+pics.length.toString()+')'))),
    ...pics.asMap().entries.map((e)=>ListTile(title:Text(p.basename(e.value['path']??'')),subtitle:Text((e.value['hint']??'').toString()),onTap:()async{final h=TextEditingController(text:(e.value['hint']??'').toString());final c=TextEditingController(text:(e.value['caption']??'').toString());await showDialog<void>(context:ctx,builder:(d)=>AlertDialog(title:const Text('Подпись скриншота'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:c,decoration:const InputDecoration(labelText:'Подпись')),TextField(controller:h,decoration:const InputDecoration(labelText:'Куда нажать / что выделено'))]),actions:[FilledButton(onPressed:(){pics[e.key]['caption']=c.text;pics[e.key]['hint']=h.text;Navigator.pop(d);refresh((){});},child:const Text('Сохранить'))]));},trailing:IconButton(icon:const Icon(Icons.delete),onPressed:()=>refresh(()=>pics.removeAt(e.key))))),
    const Text('Изображения открываются с увеличением. Для стрелок и рамок прикрепляйте заранее размеченный скриншот; поле «Куда нажать» попадёт в инструкцию и PDF.',style:TextStyle(fontSize:12))
   ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Отмена')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Сохранить'))])));
  if(ok==true&&title.text.trim().isNotEmpty){final d=await db;final data={'category':(catController.text.trim().isEmpty?'Другое':catController.text.trim()),'title':title.text.trim(),'summary':summary.text.trim(),'body':body.text.trim(),'shortcuts':shortcuts.text.trim(),'images':jsonEncode(pics),'source_url':sourceUrl.text.trim(),'updated_at':DateTime.now().toIso8601String()};if(old==null){await d.insert('knowledge_guides',data);}else{await d.update('knowledge_guides',data,where:'id=?',whereArgs:[old['id']]);}await load();}
  title.dispose();summary.dispose();body.dispose();shortcuts.dispose();sourceUrl.dispose();catController.dispose();
 }
 Future<void> remove(Map<String,Object?> r)async{final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Удалить инструкцию?'),content:Text(r['title'].toString()),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Отмена')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Удалить'))]));if(yes==true){await(await db).delete('knowledge_guides',where:'id=?',whereArgs:[r['id']]);await load();}}
 Future<Uint8List> pdf(Map<String,Object?> r)async{final fd=await rootBundle.load('assets/fonts/DejaVuSans.ttf');final font=pw.Font.ttf(fd);final doc=pw.Document();final content=<pw.Widget>[pw.Text(r['title'].toString(),style:pw.TextStyle(font:font,fontSize:19,fontWeight:pw.FontWeight.bold)),pw.SizedBox(height:8),pw.Text('Раздел: '+r['category'].toString(),style:pw.TextStyle(font:font,fontSize:10)),if((r['source_url']??'').toString().isNotEmpty)pw.Text('Источник: '+r['source_url'].toString(),style:pw.TextStyle(font:font,fontSize:9)),pw.Divider()];for(final line in (r['body']??'').toString().split('\n')){content.add(pw.Padding(padding:const pw.EdgeInsets.only(bottom:6),child:pw.Text(line,style:pw.TextStyle(font:font,fontSize:10))));}final keys=(r['shortcuts']??'').toString();if(keys.isNotEmpty){content.add(pw.Text('Сочетания клавиш',style:pw.TextStyle(font:font,fontSize:14,fontWeight:pw.FontWeight.bold)));for(final line in keys.split('\n')){content.add(pw.Text(line,style:pw.TextStyle(font:font,fontSize:10)));}}for(final im in images(r)){final f=File(im['path']);if(im['data']==null&&!(await f.exists()))continue;content.addAll([pw.SizedBox(height:12),pw.Text((im['caption']??'').toString(),style:pw.TextStyle(font:font,fontSize:11)),if((im['hint']??'').toString().isNotEmpty)pw.Text('Куда нажать: '+im['hint'].toString(),style:pw.TextStyle(font:font,fontSize:10,color:PdfColors.blue800)),pw.Image(pw.MemoryImage(im['data']!=null?base64Decode(im['data']):await f.readAsBytes()),height:300,fit:pw.BoxFit.contain)]);}doc.addPage(pw.MultiPage(pageFormat:PdfPageFormat.a4,theme:pw.ThemeData.withFont(base:font),header:(c)=>pw.Align(alignment:pw.Alignment.centerRight,child:pw.Text('IT-Мастер · База знаний',style:pw.TextStyle(font:font,fontSize:8))),footer:(c)=>pw.Center(child:pw.Text('Страница '+c.pageNumber.toString(),style:pw.TextStyle(font:font,fontSize:8))),build:(_)=>content));return Uint8List.fromList(await doc.save());}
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
          const Divider(),
          ...(r['body'] ?? '').toString().split('\\n').map((line) => Padding(
            padding: const EdgeInsets.only(bottom: 8), child: Text(line),
          )),
          if ((r['shortcuts'] ?? '').toString().isNotEmpty) ...[
            Text('Сочетания клавиш', style: Theme.of(context).textTheme.titleLarge),
            ...((r['shortcuts'] ?? '').toString().split('\\n').map((line) => Card(
              child: Padding(padding: const EdgeInsets.all(8), child: Text(line)),
            ))),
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
