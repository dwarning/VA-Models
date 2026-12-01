#!/bin/bash

cd bsim4/nmos
./run ngspice
cd ../../
cd bsim4/pmos
./run ngspice
cd ../../

cd bsim6/nmos
./run ngspice
cd ../../
cd bsim6/pmos
./run ngspice
cd ../../

cd bsimsoi/nmos
./run ngspice
cd ../../
cd bsimsoi/pmos
./run ngspice
cd ../../

cd hicum2/npn
./run ngspice
cd ../../

echo done

