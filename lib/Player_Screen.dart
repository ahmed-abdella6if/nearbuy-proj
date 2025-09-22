import 'package:aha/Xo_Game.dart';
import 'package:flutter/material.dart';

class Playerscreen extends StatelessWidget{
  @override
  static String PlayerOneName ='';
  static String PlayerTwoName ='';
  static const String routeName = 'Player Screen';
  Widget build(BuildContext context) {
    // TODO: implement build
    return Scaffold(
      appBar: AppBar(title: Text('Player Screen'),
      centerTitle: true),

     body: Column(

       children: [
         TextField(
           decoration:
           InputDecoration(labelText: 'Player one name',),
           onChanged: (text){
             PlayerOneName=text;
           },) ,
         TextField(
             decoration: InputDecoration(labelText: 'Player Two name',) ,
                 onChanged: (text){
               PlayerTwoName=text;
             },),

TextButton(onPressed: (){
  Navigator.of(context).pushNamed(XoGame.routeName);

}, child: Text('Enter The Game')),

       ],
     ),
    );
  }


}