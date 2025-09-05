import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'logic_cubit/get_list_devices/cubit.dart';
import 'logic_cubit/get_list_devices/state.dart';

class DeviceListScreen extends StatelessWidget {
  DeviceListScreen({super.key});

  void connectToESP() {}

  void connectToWiFI() {}

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocProvider(
        create: (context) => GetListDevicesCubit()..getIpAddress(),
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              spacing: 15,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => context.read<GetListDevicesCubit>(),
                      child: Container(
                        alignment: Alignment.centerLeft,
                        child: Icon(Icons.refresh_outlined),
                      ),
                    ),
                    Text("دیوایس خود را انتخاب کنید"),
                  ],
                ),

                BlocBuilder<GetListDevicesCubit, GetListDevicesState>(
                  builder: (context, state) {
                    if (state is LoadingGetData) {
                      return Center(child: Text("Loading data ......"));
                    }
                    if (state is ErrorGetData) {
                      return Center(child: Text("Error in geting data ......"));
                    }
                    if (state is SuccessGetData) {
                      print(state.listIpDevices);
                      return Expanded(
                        child: ListView.builder(
                          itemCount: state.listIpDevices?.length ?? 0,
                          itemBuilder: (context, index) {
                            return GestureDetector(
                              onTap: (){

                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    width: 3,
                                    color: Colors.white10,
                                  ),
                                ),
                                child: Text(state.listIpDevices?[index]),
                              ),
                            );
                          },
                        ),
                      );
                    }
                    return Center(child: Text("Error in geting data ......"));
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
