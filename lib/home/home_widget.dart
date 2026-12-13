import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'home_model.dart';
export 'home_model.dart';

class HomeWidget extends StatefulWidget {
  const HomeWidget({super.key});

  static String routeName = 'HOME';
  static String routePath = '/home';

  @override
  State<HomeWidget> createState() => _HomeWidgetState();
}

class _HomeWidgetState extends State<HomeWidget> {
  late HomeModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => HomeModel());
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: Color(0xFF1E293B),
        body: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                height: double.infinity,
                child: custom_widgets.HomePageMenuWidget(
                  width: double.infinity,
                  height: double.infinity,
                  onLimitationsTap: () async {
                    context.pushNamed(LimitionmenuWidget.routeName);
                  },
                  onProceduresTap: () async {
                    context.pushNamed(ProceduremenuWidget.routeName);
                  },
                  onCockpitLayoutTap: () async {
                    context.pushNamed(LayoutWidget.routeName);
                  },
                  onExamTap: () async {
                    context.pushNamed(ExamWidget.routeName);
                  },
                  onTermsOfUseTap: () async {
                    await launchURL(
                        'https://doc-hosting.flycricket.io/b737-instructor-terms-of-use/e5f1c5fb-506d-4134-b235-b8d8e6c41026/terms');
                  },
                  onPrivacyPolicyTap: () async {
                    await launchURL(
                        'https://doc-hosting.flycricket.io/b737-privacy-policy/38616bb4-855d-4b10-9db5-e657419417a4/privacy');
                  },
                  onContactUsTap: () async {
                    await launchURL('https://discord.com/invite/3jJkuQeKaz');
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
