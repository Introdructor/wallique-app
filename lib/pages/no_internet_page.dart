import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:walpixapp/bloc/internet_bloc.dart';

class NoInternetPage extends StatefulWidget {
  const NoInternetPage({Key? key}) : super(key: key);

  @override
  _NoInternetPageState createState() => _NoInternetPageState();
}

class _NoInternetPageState extends State<NoInternetPage> {
  @override
  Widget build(BuildContext context) {
    final internetbloc = context.watch<InternetBloc>();
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            const Icon(
              Icons.network_check,
              size: 100,
              color: Colors.redAccent,
            ),
            const SizedBox(height: 5),
            Text("No Internet Connection!",
                style: TextStyle(
                    color: Colors.grey[800],
                    fontSize: 18,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 5),
            const Text("Enable your wifi/mobile data",
                style: TextStyle(color: Colors.grey, fontSize: 14)),
            const SizedBox(height: 30),
            ElevatedButton(
                onPressed: () {
                  internetbloc.checkInternet();
                },
                style: ElevatedButton.styleFrom( backgroundColor: Colors.redAccent),
                child: const Text("Check Again",
                    style: TextStyle(color: Colors.white, fontSize: 16))),
          ],
        ),
      ),
    );
  }
}
