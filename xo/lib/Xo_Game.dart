import 'package:aha/Player_Screen.dart';
import 'package:flutter/material.dart';
import 'package:aha/Button.dart';

class XoGame extends StatefulWidget {
  static const String routeName = 'xo_game';

  @override
  State<XoGame> createState() => _XoGameState();
}

class _XoGameState extends State<XoGame> {
List<String> boardState =[
  '','','',
  '','','',
  '','','',
];
int playerOneScore=0;
int playertwoScore=0;

  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: Text('Xo Game'),
        centerTitle: true,

      ),
      body: Column(

        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(Playerscreen.PlayerOneName,style: TextStyle(fontSize: 20,fontWeight: FontWeight.bold)),
                    Text('$playerOneScore',style: TextStyle(fontSize: 20,fontWeight: FontWeight.bold))
                  ],
                ),Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(Playerscreen.PlayerTwoName,style: TextStyle(fontSize: 20,fontWeight: FontWeight.bold)),
                    Text('$playertwoScore',style: TextStyle(fontSize: 20,fontWeight: FontWeight.bold))
                  ],
                )

              ],

            ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              BoardButton(text: boardState[0], index: 0,onButtonClick: onButtonClick,),
              BoardButton(text: boardState[1],index: 1,onButtonClick: onButtonClick,),
              BoardButton(text: boardState[2],index: 2,onButtonClick: onButtonClick,),
],
),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BoardButton(text: boardState[3],index: 3,onButtonClick: onButtonClick,),
                BoardButton(text:boardState[4] ,index :4,onButtonClick: onButtonClick,),
                BoardButton(text:boardState[5] ,index: 5,onButtonClick: onButtonClick,),
],),
          ),
          Expanded(
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,children: [
              BoardButton(text: boardState[6],index: 6, onButtonClick: onButtonClick,),
              BoardButton(text: boardState[7],index: 7,onButtonClick: onButtonClick,),
              BoardButton(text: boardState[8],index: 8,onButtonClick:onButtonClick ,),
      ],
      ),
          )
        ],
      ),
    );
  }

int counter=0;

void onButtonClick(int index) {
  if (boardState[index] == '') {
    if (counter % 2 == 0) {
      boardState[index] = 'X';
    } else {
      boardState[index] = 'O';
    }
    counter++;
  }
    if (checkWinner('X')){
      playerOneScore++;
      clearBoard();
    }

    else if (checkWinner('O')){
     playertwoScore++;
     clearBoard();}

    else if (counter==9){

  clearBoard();}
  setState(() {

  });
  }

  bool checkWinner( String symbol) {
    for (int i = 0; i < 9; i +=3) {
      if (boardState[i] == symbol && boardState[i + 1] == symbol && boardState[i + 2] == symbol) {
        return true;
      }
    }
    for (int i = 0; i < 3; i++) {
      {
        if (boardState[i] == symbol &&
            boardState[i + 3] == symbol &&
            boardState[i + 6] == symbol) {
          return true;
        }
      }

      if (boardState[0] == symbol &&
          boardState[4] == symbol &&
          boardState[8] == symbol) {
        return true;
      }
      if (boardState[2] == symbol &&
          boardState[4] == symbol &&
          boardState[6] == symbol) {
        return true;
      }


    }
    return false;
}
void clearBoard(){
   boardState =[
    '','','',
    '','','',
    '','','',
  ];
  counter=0;
  setState(() {

  });
}

}
