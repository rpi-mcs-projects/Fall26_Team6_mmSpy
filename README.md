# Fall26_Team6_mmSpy

Before the code can be ran, the Signal Process Toolbox and Communications Toolbox in your MatLab enviroment must be installed for the code to properly run.

To run the code, run Project_Test.m in a MatLab enviroment.

In startup you will be asked if you want a fixed frequency or AudioMNIST. Type 1 for the fixed frequency or type 2 for the AudioMNIST file.
After that you will be asked if you want noise applied in the time domain or to the phase. Type 1 for the time domain or type 2 to add it to the phase.

If you wish to change the AudioMNIST file off of the one provide, it can be changed by changing the file name of the input_file variable located at the top of the code.

If you wish to change the SNR ranges that are tested, it can be changed by changing the snr_list at line 38 or line 41 depending on how you applied noise.

After running the program, you will be provide with a plot of the spectrograms at each stage of the code as well as a plot of the LSDD vs SNR.
