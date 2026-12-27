using System;
using System.Linq;
using Mono.Cecil;
using Mono.Cecil.Cil;

class P {
  static int LdcVal(Instruction i) {
    if (i == null) return int.MinValue;
    switch (i.OpCode.Code) {
      case Code.Ldc_I4_M1: return -1;
      case Code.Ldc_I4_0: return 0;
      case Code.Ldc_I4_1: return 1;
      case Code.Ldc_I4_2: return 2;
      case Code.Ldc_I4_3: return 3;
      case Code.Ldc_I4_4: return 4;
      case Code.Ldc_I4_5: return 5;
      case Code.Ldc_I4_6: return 6;
      case Code.Ldc_I4_7: return 7;
      case Code.Ldc_I4_8: return 8;
      case Code.Ldc_I4_S: return (sbyte)i.Operand;
      case Code.Ldc_I4: return (int)i.Operand;
      default: return int.MinValue;
    }
  }
  static void SetLdc(Instruction i, int v) {
    i.OpCode = OpCodes.Ldc_I4; i.Operand = v;
  }
  static int Main(string[] a) {
    string inp = a[0], outp = a[1];
    var res = new DefaultAssemblyResolver();
    res.AddSearchDirectory(System.IO.Path.GetDirectoryName(System.IO.Path.GetFullPath(inp)));
    res.AddSearchDirectory(a.Length > 2 ? a[2] : ".");
    var mod = ModuleDefinition.ReadModule(inp, new ReaderParameters { ReadWrite = false, AssemblyResolver = res });

    // The game ships two desktop builds of the same data: Windows (WinSteamPlatform, bundles in
    // StreamingAssets/Steam/Win64/) and Linux (LinuxSteamPlatform, bundles in StreamingAssets/Steam/).
    bool win = mod.GetType("Platform.WinSteamPlatform") != null;
    string steamPlatform = win ? "WinSteamPlatform" : "LinuxSteamPlatform";
    string genericPlatform = win ? "WinGenericPlatform" : "LinuxGenericPlatform";
    string aocPath = win ? "/Steam/Win64/" : "/Steam/";
    var genericType = mod.GetType("Platform." + genericPlatform);
    if (mod.GetType("Platform." + steamPlatform) == null || genericType == null) {
      Console.WriteLine("ABORT: no Windows or Linux platform in this Assembly-CSharp.dll");
      return 2;
    }
    Console.WriteLine("build: " + (win ? "Windows" : "Linux") + " (" + steamPlatform + " -> " + genericPlatform + ", bundles " + aocPath + ")");

    // 1) PlatformEnvironment..cctor: (Win|Linux)SteamPlatform.Create -> (Win|Linux)GenericPlatform.Create
    var pe = mod.GetType("PlatformEnvironment");
    var cctor = pe.Methods.First(m => m.Name == ".cctor");
    var genericCreate = genericType.Methods.First(m => m.Name == "Create" && m.Parameters.Count == 0);
    int n1 = 0;
    foreach (var i in cctor.Body.Instructions) {
      if (i.OpCode == OpCodes.Call && i.Operand is MethodReference mr && mr.Name == "Create" && mr.DeclaringType.Name == steamPlatform) {
        i.Operand = genericCreate; n1++;
      }
    }
    Console.WriteLine("1) cctor platform calls patched: " + n1);

    // 2) PCGamePlatform AOC paths: "/PC/" -> "/Steam/Win64/" (Windows) or "/Steam/" (Linux)
    int n2 = 0;
    var pgp = mod.GetType("Platform.PCGamePlatform");
    foreach (var m in pgp.Methods.Where(x => x.Name == "GetInternalAOCPath" || x.Name == "GetExternalAOCPath")) {
      foreach (var i in m.Body.Instructions) {
        if (i.OpCode == OpCodes.Ldstr && (string)i.Operand == "/PC/") { i.Operand = aocPath; n2++; }
      }
    }
    Console.WriteLine("2) AOC path strings patched: " + n2);

    // 3) PCMasterInput StartPress getter: Return(13) -> Tab(9)
    int n3 = 0;
    var pcm = mod.GetType("Platform.PCMasterInput");
    foreach (var m in pcm.Methods.Where(x => x.Name.Contains("get_StartPress"))) {
      foreach (var i in m.Body.Instructions) {
        if (LdcVal(i) == 13) { SetLdc(i, 9); n3++; }
      }
    }
    Console.WriteLine("3) PCMasterInput StartPress key patched: " + n3);

    // 3b) PCMasterInput explicit GUI getters (Input.GetKey*(KeyCode)): GUIAction* Return(13) -> 10
    //     (Unity Android 2017.4 reports the keyboard Enter as (KeyCode)10, not KeyCode.Return; Unity issue 1007047)
    int n3b = 0;
    foreach (var m in pcm.Methods.Where(x => x.Name.Contains("get_GUIAction"))) {
      foreach (var i in m.Body.Instructions) {
        if (LdcVal(i) == 13) { SetLdc(i, 10); n3b++; }
      }
    }
    Console.WriteLine("3b) PCMasterInput GUIAction getters -> (KeyCode)10: " + n3b);

    // 4) KeyboardInput.ResetKeyBindings branch 1 (player 0) key codes
    //    (Enter as (KeyCode)10: the Android keyboard's Enter is not KeyCode.Return on Unity 2017.4)
    var itDef = mod.GetTypes().First(t => t.Name == "INPUT_TYPE").Fields.Where(f => f.HasConstant)
      .ToDictionary(f => f.Name, f => Convert.ToInt32(f.Constant));
    var newKey = new System.Collections.Generic.Dictionary<string,int> {
      {"UP",273},{"DOWN",274},{"LEFT",276},{"RIGHT",275},
      {"PUNCH",10},{"KICK",27},{"JUMP",111},{"SUPER",112},{"SPECIAL",108},{"START",9}
    };
    var branch1 = new System.Collections.Generic.HashSet<int> {119,115,97,100,117,105,111,112,108,13};
    var ki = mod.GetType("Platform.KeyboardInput");
    var rkb = ki.Methods.First(m => m.Name == "ResetKeyBindings");
    int n4 = 0;
    var ins = rkb.Body.Instructions;
    for (int k = 0; k < ins.Count; k++) {
      if (ins[k].OpCode == OpCodes.Callvirt && ins[k].Operand is MethodReference sm && sm.Name == "set_Item") {
        int keyVal = LdcVal(ins[k-1]);
        int typeVal = LdcVal(ins[k-2]);
        if (!branch1.Contains(keyVal)) continue;
        string tname = itDef.FirstOrDefault(kv => kv.Value == typeVal).Key;
        if (tname != null && newKey.ContainsKey(tname)) {
          SetLdc(ins[k-1], newKey[tname]);
          Console.WriteLine("   ResetKeyBindings " + tname + ": " + keyVal + " -> " + newKey[tname]);
          n4++;
        }
      }
    }
    Console.WriteLine("4) KeyboardInput bindings patched: " + n4);

    // 5) KeyboardInput GUI getters: GUIAction* -> (KeyCode)10 (Android Enter), GUIBack* -> Escape(27), Start* -> Tab(9)
    int n5 = 0;
    foreach (var m in ki.Methods) {
      int key; string nm = m.Name;
      if (nm.StartsWith("get_GUIAction")) key = 10;
      else if (nm.StartsWith("get_GUIBack")) key = 27;
      else if (nm.StartsWith("get_Start")) key = 9;
      else continue;
      object callOperand = null;
      foreach (var i in m.Body.Instructions) {
        if (i.OpCode == OpCodes.Call && i.Operand is MethodReference mr && mr.DeclaringType.Name == "Input") { callOperand = mr; break; }
      }
      if (callOperand == null) { Console.WriteLine("   no Input call in " + nm); continue; }
      var b = m.Body;
      b.Instructions.Clear();
      b.ExceptionHandlers.Clear();
      b.Variables.Clear();
      var il2 = b.GetILProcessor();
      il2.Emit(OpCodes.Ldc_I4, key);
      il2.Emit(OpCodes.Call, (MethodReference)callOperand);
      il2.Emit(OpCodes.Ret);
      b.MaxStackSize = 2;
      Console.WriteLine("   " + nm + " -> key " + key);
      n5++;
    }
    Console.WriteLine("5) KeyboardInput GUI getters rewritten: " + n5);

    // 6) Default language: PCGamePlatform.BestLocalizationLanguage -> Language.Portuguese (5)
    int n6 = 0;
    var bl = pgp.Methods.FirstOrDefault(m => m.Name == "get_BestLocalizationLanguage");
    if (bl != null) {
      var b6 = bl.Body;
      b6.Instructions.Clear();
      b6.ExceptionHandlers.Clear();
      b6.Variables.Clear();
      var il6 = b6.GetILProcessor();
      il6.Emit(OpCodes.Ldc_I4, 5);
      il6.Emit(OpCodes.Ret);
      b6.MaxStackSize = 1;
      n6++;
    }
    Console.WriteLine("6) BestLocalizationLanguage -> Portuguese: " + n6);

    if (n1 == 0 || n2 != 2 || n3 < 1 || n3b != 3 || n4 != 10 || n5 != 7 || n6 != 1) { Console.WriteLine("ABORT: unexpected counts"); return 2; }
    mod.Write(outp);
    Console.WriteLine("written " + outp);
    return 0;
  }
}
