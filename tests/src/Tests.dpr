program Tests;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  Horse.Compression.Tests in 'Horse.Compression.Tests.pas',
  Horse.Compression in '..\..\src\Horse.Compression.pas',
  Horse.Compression.Types in '..\..\src\Horse.Compression.Types.pas';

var
  Runner : ITestRunner;
  Results : IRunResults;
  Logger : ITestLogger;
begin
  try
    Runner := TDUnitX.CreateRunner;
    Runner.UseRTTI := True;
    
    Logger := TDUnitXConsoleLogger.Create(True);
    Runner.AddLogger(Logger);

    Results := Runner.Execute;
    
    if not Results.AllPassed then
      System.ExitCode := 1
    else
      System.ExitCode := 0;

  except
    on E: Exception do
      System.Writeln(E.ClassName, ': ', E.Message);
  end;
end.
