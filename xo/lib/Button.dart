import 'package:flutter/material.dart';

class BoardButton extends StatelessWidget{
  String text ;
  int index;
  Function onButtonClick;
  BoardButton({required this.text, required this.index,required this.onButtonClick});

  Widget build(BuildContext context) {

    return Expanded(
        child:
        Container(
            margin: EdgeInsets.all(3),
            child: ElevatedButton(onPressed: (){
              onButtonClick (index);
            }, child: Text(text,
              style: TextStyle(fontWeight: FontWeight.bold,
                  fontSize: 30),))));
  }
}