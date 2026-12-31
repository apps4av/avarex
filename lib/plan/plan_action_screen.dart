import 'package:avaremp/plan/plan_create_widget.dart';
import 'package:avaremp/plan/plan_file_widget.dart';
import 'package:avaremp/plan/plan_load_save_widget.dart';
import 'package:avaremp/plan/plan_manage_widget.dart';
import 'package:avaremp/plan/plan_transfer_widget.dart';
import 'package:avaremp/widgets/tall_button_style.dart';
import 'package:flutter/material.dart';

class PlanActionScreen extends StatefulWidget {
  final int initialTab;
  const PlanActionScreen({super.key, this.initialTab = 0});
  @override
  State<StatefulWidget> createState() => PlanActionState();
}

class PlanActionState extends State<PlanActionScreen> {

  int _current = 0;

  @override
  void initState() {
    super.initState();
    _current = widget.initialTab;
  }

  @override
  void dispose() {
    super.dispose();
  }

  Widget _makeContent() {

    Widget loadSavePage = PlanLoadSaveWidget(onDone: () => Navigator.pop(context));

    Widget createPage = PlanCreateWidget(onDone: () => Navigator.pop(context));

    Widget filePage = const PlanFileWidget();

    Widget managePage = const PlanManageWidget();

    Widget transferPage = const PlanTransferWidget();

    List<Widget> pages = [];
    pages.add(loadSavePage);
    pages.add(createPage);
    pages.add(filePage);
    pages.add(managePage);
    // Transfer is available on every platform: Avidyne IFD transfer works over
    // Wi-Fi.
    pages.add(transferPage);

    return Container(
        padding: const EdgeInsets.all(5),
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(10),
            topRight: Radius.circular(10),
          ),
        ),
        child:
        Column(children: [
          Expanded(flex: 8, child: Padding(padding: const EdgeInsets.all(10), child: pages[_current])),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(mainAxisAlignment: MainAxisAlignment.end, children:[
            TextButton(
                style: TallButtonStyle.of(context, selected: _current == 0),
                child: const Text("Load & Save"),
                onPressed: () => setState(() {
                  _current = 0;
                })
            ),
            TextButton(
                style: TallButtonStyle.of(context, selected: _current == 1),
                child: const Text("Create"),
                onPressed: () => setState(() {
                  _current = 1;
                })
            ),
            TextButton(
                style: TallButtonStyle.of(context, selected: _current == 2),
                child: const Text("Brief & File"),
                onPressed: () => setState(() {
                  _current = 2;
                })
            ),
            TextButton(
                style: TallButtonStyle.of(context, selected: _current == 3),
                child: const Text("Manage"),
                onPressed: () => setState(() {
                  _current = 3;
                })
            ),
            TextButton(
                style: TallButtonStyle.of(context, selected: _current == 4),
                child: const Text("Transfer"),
                onPressed: () => setState(() {
                  _current = 4;
                })
            ),
          ])),
        ],
        )
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
      title: const Text("Plan"),
    ),
    body: _makeContent());
  }
}
