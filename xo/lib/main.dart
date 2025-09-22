
import 'package:aha/Player_Screen.dart';
import 'package:aha/Xo_Game.dart';
import 'package:flutter/material.dart';

void main(){
  runApp(MyApp());


}
class MyApp extends StatelessWidget{

  @override
  Widget build(BuildContext context) {

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      initialRoute: Playerscreen.routeName,
      routes: {
        XoGame.routeName : (context) => XoGame(),
        Playerscreen.routeName :(context) => Playerscreen(),

      },
    );
  }

}