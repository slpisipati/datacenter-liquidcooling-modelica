within ;
package RackCooling
  "Starter models: dynamic simulation of a liquid-cooled server rack (direct-to-chip) with a CDU"
  extends Modelica.Icons.Package;

  model LiquidCooledRack
    "One liquid-cooled GPU rack + CDU + facility water, with a load step and a loss-of-facility-water event"
    extends Modelica.Icons.Example;

    // ---------------- Media ----------------
    replaceable package MediumSec = Buildings.Media.Water
      "Rack (secondary/TCS) coolant. For PG25 use Buildings.Media.Antifreeze.PropyleneGlycolWater";
    package MediumFac = Buildings.Media.Water "Facility water";

    // ---------------- Rack / IT parameters ----------------
    parameter Modelica.Units.SI.HeatFlowRate Q_nom = 120e3
      "Rack IT power at 100% load";
    parameter Real fLiq(min=0, max=1) = 0.85
      "Fraction of rack heat captured by the cold plates (rest goes to room air, not modelled here)";
    parameter Integer nGPU = 72 "Number of GPUs in the rack (lumped into one average GPU node)";
    parameter Modelica.Units.SI.HeatCapacity C_GPU = 1000
      "Heat capacity per GPU incl. cold plate metal [J/K]";
    parameter Modelica.Units.SI.ThermalConductance G_GPU = 50
      "Chip-to-coolant conductance per GPU [W/K] (1/thermal resistance)";

    // ---------------- Secondary (rack) loop ----------------
    parameter Modelica.Units.SI.TemperatureDifference dT_sec = 10
      "Design coolant temperature rise across the rack";
    parameter Modelica.Units.SI.MassFlowRate mSec_flow_nominal = Q_nom*fLiq/(4180*dT_sec)
      "Secondary coolant mass flow";
    parameter Modelica.Units.SI.Volume V_coldPlate = 0.02
      "Coolant volume inside cold plates and rack manifolds";
    parameter Modelica.Units.SI.Volume V_loop = 0.2
      "Coolant volume in CDU, hoses and piping";
    parameter Modelica.Units.SI.Temperature TSupSet = Modelica.Units.Conversions.from_degC(30)
      "Secondary coolant supply temperature setpoint";

    // ---------------- CDU / facility water ----------------
    parameter Real epsCDU = 0.8 "CDU heat exchanger effectiveness";
    parameter Modelica.Units.SI.MassFlowRate mFac_flow_nominal = 4
      "Maximum facility water flow through the CDU";
    parameter Modelica.Units.SI.Temperature TFac = Modelica.Units.Conversions.from_degC(20)
      "Facility water supply temperature";

    // ---------------- Heat path: GPU -> cold plate -> coolant ----------------
    Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow heaGPU
      "GPU heat into the liquid path"
      annotation (Placement(transformation(extent={{-90,60},{-70,80}})));
    Modelica.Thermal.HeatTransfer.Components.HeatCapacitor capGPU(
      C=nGPU*C_GPU,
      T(start=Modelica.Units.Conversions.from_degC(50), fixed=true))
      "Lumped thermal mass of all GPUs + cold plates"
      annotation (Placement(transformation(extent={{-60,70},{-40,90}})));
    Modelica.Thermal.HeatTransfer.Components.ThermalConductor conGPU(G=nGPU*G_GPU)
      "Chip-to-coolant thermal conductance"
      annotation (Placement(transformation(extent={{-30,60},{-10,80}})));
    Modelica.Thermal.HeatTransfer.Sensors.TemperatureSensor senTGPU
      "Average GPU (chip) temperature"
      annotation (Placement(transformation(extent={{-40,90},{-20,110}})));

    // ---------------- Secondary loop ----------------
    Buildings.Fluid.Movers.FlowControlled_m_flow pum(
      redeclare package Medium = MediumSec,
      m_flow_nominal=mSec_flow_nominal,
      dp_nominal=res.dp_nominal + hexCDU.dp1_nominal,
      nominalValuesDefineDefaultPressureCurve=true,
      addPowerToMedium=false,
      energyDynamics=Modelica.Fluid.Types.Dynamics.FixedInitial)
      "Secondary (CDU) pump, constant flow. dp_nominal = sum of loop pressure drops (cold plates 50 kPa + CDU 20 kPa)"
      annotation (Placement(transformation(extent={{-60,-10},{-40,10}})));
    Buildings.Fluid.Sensors.TemperatureTwoPort senTSup(
      redeclare package Medium = MediumSec,
      m_flow_nominal=mSec_flow_nominal,
      T_start=TSupSet) "Coolant supply temperature to the rack"
      annotation (Placement(transformation(extent={{-30,-10},{-10,10}})));
    Buildings.Fluid.MixingVolumes.MixingVolume volCP(
      redeclare package Medium = MediumSec,
      m_flow_nominal=mSec_flow_nominal,
      V=V_coldPlate,
      nPorts=2,
      T_start=TSupSet + 5,
      energyDynamics=Modelica.Fluid.Types.Dynamics.FixedInitial)
      "Coolant inside the cold plates"
      annotation (Placement(transformation(extent={{0,20},{20,40}})));
    Buildings.Fluid.FixedResistances.PressureDrop res(
      redeclare package Medium = MediumSec,
      m_flow_nominal=mSec_flow_nominal,
      dp_nominal=50e3) "Cold plate + manifold pressure drop"
      annotation (Placement(transformation(extent={{30,-10},{50,10}})));
    Buildings.Fluid.Sensors.TemperatureTwoPort senTRet(
      redeclare package Medium = MediumSec,
      m_flow_nominal=mSec_flow_nominal,
      T_start=TSupSet + dT_sec) "Coolant return temperature from the rack"
      annotation (Placement(transformation(extent={{60,-10},{80,10}})));
    Buildings.Fluid.MixingVolumes.MixingVolume volLoo(
      redeclare package Medium = MediumSec,
      m_flow_nominal=mSec_flow_nominal,
      V=V_loop,
      nPorts=3,
      T_start=TSupSet,
      energyDynamics=Modelica.Fluid.Types.Dynamics.FixedInitial)
      "Coolant in CDU, hoses and piping (main thermal buffer)"
      annotation (Placement(transformation(extent={{-90,-50},{-70,-30}})));
    Buildings.Fluid.Sources.Boundary_pT bou(
      redeclare package Medium = MediumSec,
      nPorts=1) "Pressure reference (acts like the expansion tank)"
      annotation (Placement(transformation(extent={{-120,-70},{-100,-50}})));

    // ---------------- CDU heat exchanger + facility water ----------------
    Buildings.Fluid.HeatExchangers.ConstantEffectiveness hexCDU(
      redeclare package Medium1 = MediumSec,
      redeclare package Medium2 = MediumFac,
      m1_flow_nominal=mSec_flow_nominal,
      m2_flow_nominal=mFac_flow_nominal,
      dp1_nominal=20e3,
      dp2_nominal=20e3,
      eps=epsCDU) "CDU liquid-to-liquid heat exchanger"
      annotation (Placement(transformation(extent={{40,-60},{20,-40}})));
    Buildings.Fluid.Sources.MassFlowSource_T souFac(
      redeclare package Medium = MediumFac,
      use_m_flow_in=true,
      T=TFac,
      nPorts=1) "Facility water supply"
      annotation (Placement(transformation(extent={{-10,-100},{10,-80}})));
    Buildings.Fluid.Sources.Boundary_pT sinFac(
      redeclare package Medium = MediumFac,
      nPorts=1) "Facility water return"
      annotation (Placement(transformation(extent={{80,-100},{60,-80}})));

    // ---------------- Signals: load profile, events, control ----------------
    Modelica.Blocks.Sources.TimeTable loaFra(
      table=[0, 0.6; 600, 0.6; 600, 1.0; 3600, 1.0])
      "IT load fraction: step from 60% to 100% at t = 600 s"
      annotation (Placement(transformation(extent={{-150,60},{-130,80}})));
    Modelica.Blocks.Math.Gain gaiLoa(k=Q_nom*fLiq) "Load fraction -> heat to liquid [W]"
      annotation (Placement(transformation(extent={{-120,60},{-100,80}})));
    Modelica.Blocks.Sources.Constant mSec(k=mSec_flow_nominal) "Secondary flow setpoint"
      annotation (Placement(transformation(extent={{-100,20},{-80,40}})));
    Modelica.Blocks.Sources.Constant TSet(k=TSupSet) "Supply temperature setpoint"
      annotation (Placement(transformation(extent={{-150,-130},{-130,-110}})));
    Modelica.Blocks.Continuous.LimPID conPID(
      controllerType=Modelica.Blocks.Types.SimpleController.PI,
      k=0.5,
      Ti=60,
      yMax=1,
      yMin=0.05,
      initType=Modelica.Blocks.Types.Init.InitialOutput,
      y_start=0.6)
      "Facility valve controller. NOTE: u_s = measured T, u_m = setpoint, so output rises when coolant is too warm"
      annotation (Placement(transformation(extent={{-110,-110},{-90,-90}})));
    Modelica.Blocks.Sources.TimeTable facAva(
      table=[0, 1; 1800, 1; 1800, 0.001; 1920, 0.001; 1920, 1; 3600, 1])
      "Facility water availability: loss of facility water for 120 s at t = 1800 s"
      annotation (Placement(transformation(extent={{-110,-150},{-90,-130}})));
    Modelica.Blocks.Math.Product mulAva "Controller output x availability"
      annotation (Placement(transformation(extent={{-70,-120},{-50,-100}})));
    Modelica.Blocks.Math.Gain gaiFac(k=mFac_flow_nominal) "Fraction -> facility mass flow"
      annotation (Placement(transformation(extent={{-40,-120},{-20,-100}})));

    // ---------------- Results to plot (deg C) ----------------
    Modelica.Units.NonSI.Temperature_degC TGPU = Modelica.Units.Conversions.to_degC(senTGPU.T)
      "Average GPU temperature";
    Modelica.Units.NonSI.Temperature_degC TSup = Modelica.Units.Conversions.to_degC(senTSup.T)
      "Coolant supply to rack";
    Modelica.Units.NonSI.Temperature_degC TRet = Modelica.Units.Conversions.to_degC(senTRet.T)
      "Coolant return from rack";
    Modelica.Units.SI.HeatFlowRate QCDU = hexCDU.Q2_flow "Heat moved to facility water";
    Modelica.Units.SI.MassFlowRate mFac = souFac.m_flow_in "Facility water flow";

  equation
    // Heat path
    connect(loaFra.y, gaiLoa.u)
      annotation (Line(points={{-129,70},{-122,70}}, color={0,0,127}));
    connect(gaiLoa.y, heaGPU.Q_flow)
      annotation (Line(points={{-99,70},{-90,70}}, color={0,0,127}));
    connect(heaGPU.port, capGPU.port)
      annotation (Line(points={{-70,70},{-50,70}}, color={191,0,0}));
    connect(capGPU.port, conGPU.port_a)
      annotation (Line(points={{-50,70},{-30,70}}, color={191,0,0}));
    connect(conGPU.port_b, volCP.heatPort)
      annotation (Line(points={{-10,70},{0,70},{0,30}}, color={191,0,0}));
    connect(senTGPU.port, capGPU.port)
      annotation (Line(points={{-40,100},{-50,100},{-50,70}}, color={191,0,0}));

    // Secondary loop: pump -> supply sensor -> cold plates -> resistance -> return sensor -> CDU -> loop volume -> pump
    connect(mSec.y, pum.m_flow_in)
      annotation (Line(points={{-79,30},{-50,30},{-50,12}}, color={0,0,127}));
    connect(pum.port_b, senTSup.port_a)
      annotation (Line(points={{-40,0},{-30,0}}, color={0,127,255}));
    connect(senTSup.port_b, volCP.ports[1])
      annotation (Line(points={{-10,0},{10,0},{10,20}}, color={0,127,255}));
    connect(volCP.ports[2], res.port_a)
      annotation (Line(points={{10,20},{30,20},{30,0}}, color={0,127,255}));
    connect(res.port_b, senTRet.port_a)
      annotation (Line(points={{50,0},{60,0}}, color={0,127,255}));
    connect(senTRet.port_b, hexCDU.port_a1)
      annotation (Line(points={{80,0},{40,0},{40,-44}}, color={0,127,255}));
    connect(hexCDU.port_b1, volLoo.ports[1])
      annotation (Line(points={{20,-44},{-80,-44},{-80,-50}}, color={0,127,255}));
    connect(volLoo.ports[2], pum.port_a)
      annotation (Line(points={{-80,-50},{-60,-50},{-60,0}}, color={0,127,255}));
    connect(bou.ports[1], volLoo.ports[3])
      annotation (Line(points={{-100,-60},{-80,-60},{-80,-50}}, color={0,127,255}));

    // Facility side
    connect(souFac.ports[1], hexCDU.port_a2)
      annotation (Line(points={{10,-90},{20,-90},{20,-56}}, color={0,127,255}));
    connect(hexCDU.port_b2, sinFac.ports[1])
      annotation (Line(points={{40,-56},{60,-56},{60,-90}}, color={0,127,255}));

    // Control: measured supply T into u_s, setpoint into u_m (reverse-acting)
    connect(senTSup.T, conPID.u_s)
      annotation (Line(points={{-20,11},{-112,11},{-112,-100}}, color={0,0,127}));
    connect(TSet.y, conPID.u_m)
      annotation (Line(points={{-129,-120},{-100,-120},{-100,-112}}, color={0,0,127}));
    connect(conPID.y, mulAva.u1)
      annotation (Line(points={{-89,-100},{-72,-100},{-72,-104}}, color={0,0,127}));
    connect(facAva.y, mulAva.u2)
      annotation (Line(points={{-89,-140},{-72,-140},{-72,-116}}, color={0,0,127}));
    connect(mulAva.y, gaiFac.u)
      annotation (Line(points={{-49,-110},{-42,-110}}, color={0,0,127}));
    connect(gaiFac.y, souFac.m_flow_in)
      annotation (Line(points={{-19,-110},{-12,-110},{-12,-82}}, color={0,0,127}));

    annotation (
      experiment(StopTime=3600, Tolerance=1e-6),
      Documentation(info="<html>
<p>Starter model of one liquid-cooled GPU rack (direct-to-chip cold plates) with a CDU.</p>
<ul>
<li>GPU heat (load profile x liquid fraction) flows through a lumped GPU/cold-plate mass and a chip-to-coolant conductance into the coolant.</li>
<li>A constant-flow secondary pump circulates coolant through the cold plates and a constant-effectiveness CDU heat exchanger.</li>
<li>A PI controller varies facility water flow to hold the coolant supply temperature at the setpoint.</li>
</ul>
<p>Test events: (1) IT load step 60% to 100% at 600 s; (2) loss of facility water for 120 s at 1800 s.</p>
<p>Plot: TGPU, TSup, TRet, QCDU, mFac. All parameter values are illustrative; replace them with testbed or vendor data.</p>
</html>"));
  end LiquidCooledRack;

end RackCooling;
