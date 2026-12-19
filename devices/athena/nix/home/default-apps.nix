{ lib, pkgs, ... }:

{
  home.activation.mupdfDefaultPdf = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${lib.getExe pkgs.duti} -s org.nixos.mupdf .pdf all
  '';
}
