import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';

void main() {
  runApp(const TicTacToeApp());
}

class TicTacToeApp extends StatelessWidget {
  const TicTacToeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const TicTacToePage(),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
    );
  }
}

class TicTacToePage extends StatefulWidget {
  const TicTacToePage({super.key});

  @override
  State<TicTacToePage> createState() => _TicTacToePageState();
}

class _TicTacToePageState extends State<TicTacToePage>
    with SingleTickerProviderStateMixin {
  static const int boardSize = 9;
  List<String> board = List.filled(boardSize, "");
  String currentPlayer = "X";
  bool gameOver = false;
  int xScore = 0;
  int oScore = 0;

  late AnimationController _controller;

  late WebSocketChannel channel;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    channel = WebSocketChannel.connect(Uri.parse("ws://yourserver.com:8080"));

    channel.stream.listen((data) {
      handleIncoming(jsonDecode(data));
    });
  }

  void handleIncoming(dynamic data) {
    if (data["type"] == "move") {
      setState(() {
        board[data["index"]] = data["player"];
      });
      checkWinner();
      if (!gameOver) currentPlayer = currentPlayer == "X" ? "O" : "X";
    }

    if (data["type"] == "reset") {
      resetGame(local: false);
    }
  }

  void sendMove(int index) {
    channel.sink.add(
      jsonEncode({"type": "move", "index": index, "player": currentPlayer}),
    );
  }

  void handleTap(int index) {
    if (board[index] != "" || gameOver) return;

    setState(() {
      board[index] = currentPlayer;
      _controller.forward(from: 0);
    });

    sendMove(index);
    checkWinner();

    if (!gameOver) currentPlayer = currentPlayer == "X" ? "O" : "X";
  }

  void checkWinner() {
    List<List<int>> winPatterns = [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6],
    ];

    for (var p in winPatterns) {
      String a = board[p[0]];
      String b = board[p[1]];
      String c = board[p[2]];

      if (a != "" && a == b && a == c) {
        gameOver = true;

        if (a == "X") xScore++;
        if (a == "O") oScore++;

        showWinnerDialog("Player $a wins!");
        return;
      }
    }

    if (!board.contains("")) {
      gameOver = true;
      showWinnerDialog("Draw!");
    }
  }

  void showWinnerDialog(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(msg),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              resetGame();
              channel.sink.add(jsonEncode({"type": "reset"}));
            },
            child: const Text("Next Match"),
          ),
        ],
      ),
    );
  }

  void resetGame({bool local = true}) {
    setState(() {
      board = List.filled(boardSize, "");
      currentPlayer = "X";
      gameOver = false;
      xScore = 0;
      oScore = 0;
    });

    if (local) channel.sink.add(jsonEncode({"type": "reset"}));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Tic Tac Toe ✖️⭕"), centerTitle: true),
      body: Column(
        children: [
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              scoreCard("X", xScore, Colors.blue),
              scoreCard("O", oScore, Colors.red),
            ],
          ),

          const SizedBox(height: 20),

          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 1,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: boardSize,
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () => handleTap(index),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        board[index],
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: board[index] == "X" ? Colors.blue : Colors.red,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          ElevatedButton(onPressed: resetGame, child: const Text("Restart")),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget scoreCard(String player, int score, Color color) {
    return Column(
      children: [
        Text(
          "Player $player",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "$score",
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
